class_name QuestIcon
extends RefCounted
## El "!" de las misiones, igual en el mundo (QuestWorld.QuestMark), el HUD ("Ahora:") y el diario (R2.5):
## - historia: dorado, alto, con un piquito hacia abajo (señala a quien lo tiene) y, en el mundo, un halo que respira;
## - secundaria: celeste, redonda y más chica.
## Todo con rectángulos enteros, para que quede nítido.

const OUT: Color = Color(0.13, 0.09, 0.08)
const STORY: Color = Color(1.0, 0.78, 0.2)
const STORY_HI: Color = Color(1.0, 0.95, 0.6)
const STORY_LO: Color = Color(0.8, 0.5, 0.12)
const SIDE: Color = Color(0.45, 0.8, 1.0)
const SIDE_HI: Color = Color(0.82, 0.96, 1.0)


## `c`: centro (entero). `big`: el tamaño del mundo; sin `big`, el del HUD y el diario. `glow`: halo (solo historia).
static func paint(ci: CanvasItem, c: Vector2, story: bool, big: bool = false, glow: float = 0.0) -> void:
	if story:
		if glow > 0.0:
			ci.draw_circle(c + Vector2(0, -1), 13.0 if big else 9.0, Color(1.0, 0.8, 0.3, glow * 0.6))
			ci.draw_circle(c + Vector2(0, -1), 9.0 if big else 6.0, Color(1.0, 0.85, 0.4, glow))
		if big:
			_rects(ci, c, OUT, [[-6, -11, 12, 19], [-3, 8, 6, 2], [-2, 10, 4, 1], [-1, 11, 2, 1]])
			_rects(ci, c, STORY, [[-5, -10, 10, 17]])
			_rects(ci, c, STORY_HI, [[-5, -10, 10, 2]])
			_rects(ci, c, STORY_LO, [[-5, 5, 10, 2], [-2, 8, 4, 1], [-1, 9, 2, 1]])
			_rects(ci, c, OUT, [[-1, -8, 3, 8], [-1, 2, 3, 3]])
		else:
			_rects(ci, c, OUT, [[-4, -7, 8, 13], [-2, 6, 4, 1], [-1, 7, 2, 1]])
			_rects(ci, c, STORY, [[-3, -6, 6, 11]])
			_rects(ci, c, STORY_HI, [[-3, -6, 6, 1]])
			_rects(ci, c, STORY_LO, [[-3, 4, 6, 1], [-1, 6, 2, 1]])
			_rects(ci, c, OUT, [[-1, -5, 2, 5], [-1, 1, 2, 2]])
		return
	# Redonda (octógono de 12 px), la misma en el mundo y en el diario: más chica se leía como un "0".
	_rects(ci, c, OUT, [[-3, -6, 6, 12], [-5, -4, 10, 8], [-4, -5, 8, 10]])
	_rects(ci, c, SIDE, [[-2, -5, 4, 10], [-4, -3, 8, 6], [-3, -4, 6, 8]])
	_rects(ci, c, SIDE_HI, [[-2, -5, 4, 1], [-3, -4, 1, 1]])
	_rects(ci, c, OUT, [[-1, -4, 2, 5], [-1, 2, 2, 2]])


## Una fila del diario: el "!" chico a la izquierda y `content` al lado.
static func row(content: Control, story: bool) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var b := Badge.new()
	b.story = story
	b.name = "StoryIcon" if story else "SideIcon"
	h.add_child(b)
	h.add_child(content)
	return h


## El "!" chico como control (para filas de interfaz).
class Badge extends Control:
	var story: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(10, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		QuestIcon.paint(self, Vector2(5, 9), story)


static func _rects(ci: CanvasItem, c: Vector2, col: Color, list: Array) -> void:
	for r: Array in list:
		ci.draw_rect(Rect2(c.x + r[0], c.y + r[1], r[2], r[3]), col)
