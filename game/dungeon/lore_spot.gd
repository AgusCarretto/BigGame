class_name LoreSpot
extends Node2D
## R3.8c: una lectura en la pared norte de una sala (data/lecturas.json): una placa tallada (inscripción de los
## fundadores), un papel clavado (nota de alguien que bajó después) o un rayado bajito (el de Leo). Dibujada por código,
## de un tamaño que se distingue en el celular. Se lee con el botón de acción desde el piso de abajo, nunca con la sala
## en pelea (`busy` dice si hay enemigos vivos).
## El origen es la esquina de arriba a la izquierda de la baldosa de pared donde va (la fila de abajo de la pared).

signal read(entry: Dictionary)

const OUT := Color(0.12, 0.09, 0.08)
const STONE := Color(0.6, 0.56, 0.5)
const STONE_LIGHT := Color(0.76, 0.72, 0.64)
const STONE_DARK := Color(0.36, 0.33, 0.29)
const CARVE := Color(0.22, 0.19, 0.17)
const PAPER := Color(0.9, 0.85, 0.72)
const PAPER_EDGE := Color(0.56, 0.48, 0.36)
const INK := Color(0.3, 0.25, 0.22)
const PIN := Color(0.62, 0.16, 0.12)
const CHALK := Color(0.92, 0.9, 0.82, 0.6)

var entry: Dictionary = {}
## Si la sala está en pelea (no se puede leer): lo pregunta en cada paso de física.
var busy: Callable
## Falso: solo el dibujo, sin botón de Leer (la nota del aventurero junto a su mochila, que se lee en la escena del dash).
var readable: bool = true
var _use: Interactable


func _ready() -> void:
	z_index = -15
	if not readable:
		queue_redraw()
		return
	name = "Lore_" + str(entry.get("id", ""))
	_use = Interactable.new()
	_use.name = "Use"
	_use.verb = Interactable.Verb.READ
	_use.reach = 30.0
	_use.position = Vector2(16, 44)
	_use.bubble_offset = Vector2(0, -50)
	_use.used.connect(func() -> void: read.emit(entry))
	add_child(_use)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if _use:
		_use.enabled = not (busy.is_valid() and bool(busy.call()))


func use_point() -> Interactable:
	return _use


func _draw() -> void:
	match str(entry.get("tipo", "nota")):
		"inscripcion":
			_plaque()
		"rayado":
			_scratch()
		_:
			_note()


## Placa de piedra más clara que la pared, con bisel y tres renglones tallados.
func _plaque() -> void:
	var r := Rect2(3, 8, 26, 17)
	draw_rect(r.grow(1.0), OUT)
	draw_rect(r, STONE)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), STONE_LIGHT)
	draw_rect(Rect2(r.position, Vector2(1, r.size.y)), STONE_LIGHT)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), STONE_DARK)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), STONE_DARK)
	var widths: Array = [[3, 6, 4, 5], [5, 3, 7], [4, 6, 3]]
	for row: int in widths.size():
		var x: float = r.position.x + 3.0
		for w: int in widths[row]:
			draw_rect(Rect2(x, r.position.y + 4.0 + row * 4.0, w, 1), CARVE)
			draw_rect(Rect2(x, r.position.y + 5.0 + row * 4.0, w, 1), STONE_LIGHT)
			x += float(w) + 2.0


## Papel clavado: claro, con el borde oscuro, renglones de tinta, la punta doblada y el clavo arriba.
func _note() -> void:
	var r := Rect2(9, 6, 14, 18)
	draw_rect(r.grow(1.0), OUT)
	draw_rect(r, PAPER)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), PAPER_EDGE)
	draw_rect(Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), PAPER_EDGE)
	for row: int in 4:
		var w: float = [10.0, 8.0, 10.0, 6.0][row]
		draw_rect(Rect2(r.position + Vector2(2, 5 + row * 3), Vector2(w, 1)), INK)
	# La punta de abajo a la derecha, doblada.
	draw_rect(Rect2(r.end - Vector2(3, 3), Vector2(3, 3)), PAPER_EDGE)
	draw_rect(Rect2(r.end - Vector2(3, 3), Vector2(1, 1)), PAPER)
	draw_rect(Rect2(r.position + Vector2(r.size.x / 2.0 - 1.0, 1), Vector2(3, 3)), OUT)
	draw_rect(Rect2(r.position + Vector2(r.size.x / 2.0 - 1.0, 1), Vector2(2, 2)), PIN)


## Rayado de nene, bajito: "LEO" con una piedra y una baba con cara de enojada.
func _scratch() -> void:
	var o := Vector2(2, 18)
	# L
	_chalk(o, o + Vector2(0, 6))
	_chalk(o + Vector2(0, 6), o + Vector2(3, 6))
	# E
	_chalk(o + Vector2(5, 0), o + Vector2(5, 6))
	_chalk(o + Vector2(5, 0), o + Vector2(8, 0))
	_chalk(o + Vector2(5, 3), o + Vector2(7, 3))
	_chalk(o + Vector2(5, 6), o + Vector2(8, 6))
	# O
	_chalk(o + Vector2(10, 0), o + Vector2(13, 0))
	_chalk(o + Vector2(10, 6), o + Vector2(13, 6))
	_chalk(o + Vector2(10, 0), o + Vector2(10, 6))
	_chalk(o + Vector2(13, 0), o + Vector2(13, 6))
	# La baba: una loma con dos ojitos y cejas de enojada.
	var b := Vector2(17, 25)
	var pts := PackedVector2Array([b, b + Vector2(1, -3), b + Vector2(4, -5), b + Vector2(8, -5), b + Vector2(11, -3), b + Vector2(12, 0), b])
	draw_polyline(pts, CHALK, 1.0)
	draw_rect(Rect2(b + Vector2(4, -3), Vector2(1, 1)), CHALK)
	draw_rect(Rect2(b + Vector2(8, -3), Vector2(1, 1)), CHALK)
	_chalk(b + Vector2(3, -5), b + Vector2(5, -4))
	_chalk(b + Vector2(9, -4), b + Vector2(7, -5))


func _chalk(a: Vector2, b: Vector2) -> void:
	draw_line(a + Vector2(0.5, 0.5), b + Vector2(0.5, 0.5), CHALK, 1.0)
