class_name HeroStage
extends Panel
## R3.9a: el personaje en su pedestal de piedra, con lo que lleva puesto y una luz cálida detrás (pantalla de
## personaje). El personaje y el pedestal van a la misma escala entera. Tocarlo prueba la espada y lo gira un cuarto
## (como en la creación); `gesture()` levanta los brazos (al gastar un punto).

## Hacia dónde mira: cada prueba de espada lo gira un cuarto.
const TURNS: Array[Vector2] = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]

var visual: CharacterVisual
var zoom: int = 2
var _turn: int = 0
var _busy: bool = false
var _gesture_t: SceneTreeTimer


func _init(stage_size: Vector2, scale_: int) -> void:
	name = "Stage"
	size = stage_size
	zoom = scale_
	add_theme_stylebox_override("panel", MenuArt.style("hueco"))
	clip_contents = true
	gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
			try_sword())
	var glow := Glow.new()
	glow.size = size
	glow.zoom = zoom
	add_child(glow)
	var ped := TextureRect.new()
	ped.name = "Pedestal"
	ped.texture = MenuArt.pedestal_texture()
	ped.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ped.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ped.size = Vector2(64, 20) * zoom
	ped.position = Vector2(floorf((size.x - ped.size.x) / 2.0), size.y - ped.size.y - 3 * zoom)
	ped.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ped)
	visual = CharacterVisual.new()
	visual.name = "Hero"
	visual.scale = Vector2(zoom, zoom)
	# Los pies en el centro de la cara de arriba del pedestal.
	visual.position = Vector2(roundf(size.x / 2.0), ped.position.y + 9 * zoom)
	add_child(visual)
	visual.anim_finished.connect(func(_a: String) -> void:
		if not _busy:
			return
		_busy = false
		_turn = (_turn + 1) % TURNS.size()
		visual.play("idle", TURNS[_turn]))


## Arma al personaje con su cuerpo, sus colores y el brillo del arma.
func refresh() -> void:
	visual.build(Progress.hero_body())
	visual.apply_look(Progress.hero_look())
	_turn = 0
	_busy = false
	visual.play("idle", Vector2.DOWN)
	var st: Dictionary = Progress.player_stats()
	var lv: int = int(st.get("nivel_arma", 0))
	var tint: String = str(st.get("tinte_arma", ""))
	visual.set_glow("weapon", 0.0 if lv == 0 and tint == "" else clampf(0.25 + 0.15 * lv, 0.0, 1.0), Color(tint) if tint != "" else Color(1.0, 0.85, 0.5))


## Un tajo hacia donde mira; al terminar, gira un cuarto.
func try_sword() -> void:
	if _busy:
		return
	_busy = true
	visual.play_for("slash", TURNS[_turn], 0.45)
	_sfx("swish")


## Levanta los brazos un momento (gastar un punto) y vuelve a quedarse quieto.
func gesture() -> void:
	_busy = false
	_turn = 0
	visual.play("spellcast" if visual.has_anim("spellcast") else "slash", Vector2.DOWN)
	var t: SceneTreeTimer = get_tree().create_timer(0.75, true, false, true)
	_gesture_t = t
	t.timeout.connect(func() -> void:
		if _gesture_t == t and is_instance_valid(visual):
			visual.play("idle", Vector2.DOWN))


func gesturing() -> bool:
	return visual.anim == "spellcast" or (visual.anim == "slash" and not _busy)


func _sfx(id: String) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_sfx", id, 1.0)


## Luz cálida detrás del personaje: un óvalo que se aclara hacia el medio (en bandas, sin suavizado).
class Glow extends Control:
	var zoom: int = 2

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = Vector2(size.x / 2.0, size.y * 0.55)
		for i: int in 4:
			var rx: float = (32.0 - i * 6.5) * zoom
			var ry: float = (26.0 - i * 5.5) * zoom
			var pts := PackedVector2Array()
			for k: int in 32:
				var a: float = TAU * k / 32.0
				pts.append((c + Vector2(cos(a) * rx, sin(a) * ry)).floor())
			draw_colored_polygon(pts, Color(0.95, 0.7, 0.4, 0.04))
