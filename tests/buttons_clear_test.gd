extends "res://tests/test_base.gd"
## R3.11b: en la mazmorra, nada que haya que usar (palancas, cofres, puertas, salidas, la fuente, el altar, la mochila,
## la firma y el pozo) queda debajo de los botones táctiles cuando el jugador está al lado. Para cada pieza de cada sala
## de la zona 1 (y del piso de prueba), en pantallas de 16:9 a 19,5:9, pone la cámara donde la pondría el jugador parado
## junto a la pieza (dentro del área de la sala con el margen de los botones: DungeonFloor.camera_area) y comprueba que
## ningún botón tape la pieza (TouchControls.button_layout, con todos los botones a la vista). Un botón puede rozar el
## borde (EDGE px), nunca taparla.

const FLOORS: Array[String] = ["prueba", "piso1", "piso2", "piso3", "piso4", "piso5"]
## Letras de lo que se usa: L palanca, C cofre, X escalera, ^ subida, O portal, $ fuente, & altar, m mochila, f firma,
## d pozo de los deseos.
const PIECES: String = "LCX^O$&mfd"
## Pantallas: 16:9, 2:1, 19,5:9 a 720 de alto y un iPhone 13 (2532×1170 a escala 3).
const VIEWS: Array[Vector2] = [Vector2(640, 360), Vector2(720, 360), Vector2(780, 360), Vector2(844, 390)]
## Lo que un botón puede rozar del borde de la pieza (px de pantalla).
const EDGE: float = 6.0

var _checked: int = 0


func _initialize() -> void:
	var margin: Vector2 = DungeonFloor.button_margin()
	_check(margin.x >= 64.0, "la cámara deja margen a la derecha en la mazmorra (%d px)" % int(margin.x))
	var bad: Array[String] = _blocked(margin)
	_check(_checked > 100, "se revisaron %d piezas" % _checked)
	_check_eq(bad, [], "ninguna pieza queda debajo de un botón")

	_section("Sin el margen, el test lo nota")
	var without: int = _blocked(Vector2.ZERO).size()
	_check(without > 0, "sin el margen, %d piezas quedan bajo un botón" % without)
	_finish()


## Las piezas tapadas por un botón con este margen de cámara (texto de cada una).
func _blocked(margin: Vector2) -> Array[String]:
	_checked = 0
	var bad: Array[String] = []
	for f: String in FLOORS:
		var plan := FloorPlan.load_floor("res://data/rooms/zona1/%s.json" % f)
		if not plan.errors.is_empty():
			bad.append("%s: %s" % [f, plan.errors])
			continue
		for r: Dictionary in plan.rooms:
			var area: Rect2 = DungeonFloor.camera_area(r, margin)
			var spots: Array[Rect2] = []
			for letter: String in PIECES:
				for t: Vector2i in FloorPlan.letters(r, letter):
					spots.append(Rect2(Vector2(t * FloorPlan.TILE), Vector2.ONE * FloorPlan.TILE))
			var room_px: Rect2 = FloorPlan.px_rect(r)
			for d: Dictionary in plan.doors:
				if d["a"] == r["id"] or d["b"] == r["id"]:
					var g: Rect2 = FloorPlan.gap_px(d).intersection(room_px)
					if g.has_area():
						spots.append(g)
			for s: Rect2 in spots:
				_checked += 1
				for v: Vector2 in VIEWS:
					var hit: String = _hit(s, area, v)
					if hit != "":
						bad.append("%s/%s pieza %s con %dx%d: %s" % [f, r["id"], s.position / FloorPlan.TILE, int(v.x), int(v.y), hit])
						break
	return bad


## El botón que tapa la pieza `s` (rect del mundo) con la cámara puesta por el jugador al lado, o "".
func _hit(s: Rect2, area: Rect2, view: Vector2) -> String:
	var cam: Vector2 = GameCamera.clamp_to(s.get_center() + Vector2(0, -16), area, view)
	var on_screen := Rect2(s.position - cam + view / 2.0, s.size).grow(-EDGE)
	var layout: Dictionary = TouchControls.button_layout(view)
	for action: StringName in layout:
		var c: Vector2 = layout[action][0]
		var r: float = float(layout[action][1])
		var nearest := Vector2(clampf(c.x, on_screen.position.x, on_screen.end.x), clampf(c.y, on_screen.position.y, on_screen.end.y))
		if nearest.distance_to(c) < r:
			return String(action)
	return ""
