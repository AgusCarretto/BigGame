class_name Fishing
extends Node2D
## La pesca (hito 6; docs/diseno/mundo.md, sección 9; valores en data/pesca.json). Un solo botón (el de ataque, que
## frente al agua dice "Pescar"):
## 1. cargar: mantener llena la barra de fuerza; al soltar, el corcho cae más cerca o más lejos (lejos = más grande);
## 2. esperar: el corcho flota y hace picaditas falsas;
## 3. picada: "!" sobre el personaje, el corcho se hunde y el celu vibra; hay que tocar a tiempo (0,5 s; 0,3 los raros);
## 4. recoger: un arco al costado con una zona verde que se mueve según el pez; mantener sube el indicador, soltar lo
##    baja; adentro de la zona se llena la captura, afuera se vacía;
## 5. el pez sale saltando, con su nombre, su tamaño y "¡Nuevo!" la primera vez.
## Dónde: muelle (lago), orilla (peces chicos), arroyo (truchas) y el estanque escondido (raros); algunos solo de día o
## de noche. Debajo del muelle, una moneda vieja por día. De noche, el Viejo Bigotes se ve bajo el muelle (no se pesca).
## La caña de bambú la da Simón la primera tarde en el muelle (historia.md 11.7), con el tutorial.

signal message(text: String)
signal caught(id: String, cm: int, first: bool)
## La escena de Simón en el muelle: Main la cuenta (diálogo) y después llama a start_tutorial().
signal simon_scene
## Termina la escena (después de la primera mojarra): Main cuenta las últimas líneas de Simón.
signal tutorial_done
## Una misión avanzó por la pesca (el Viejo Bigotes cortó la línea).
signal quest_moved(id: String)

enum Phase { IDLE, CHARGE, WAIT, BITE, REEL, SHOW }

const OUT: Color = Color(0.12, 0.08, 0.07)
const SHEET: Texture2D = preload("res://assets/propio/peces.png")

var village: Village
var cfg: Dictionary
var phase: Phase = Phase.IDLE
var spot: String = ""
var tutorial: bool = false
var fish_id: String = ""
var fish_cm: int = 0
var coin: bool = false
var charge: float = 0.0
var bobber: Vector2 = Vector2.ZERO
var indicator: float = 0.0
var zone: float = 0.5
var progress: float = 0.0
var _t: float = 0.0
var _wait: float = 0.0
var _nibbles: Array[float] = []
var _bite_left: float = 0.0
var _zone_t: float = 0.0
var _zone_target: float = 0.5
var _reel_t: float = 0.0
var _show_t: float = 0.0
var _fish_from: Vector2
var _player: Player
var _spot_it: Interactable
var _look: Vector2 = Vector2.DOWN
var _was_held: bool = false
var _hint: Label
var _result: Label
var _bigotes: Sprite2D
var _rng := RandomNumberGenerator.new()


func setup(v: Village) -> void:
	village = v


## Semilla fija para los tests (R2.4): sin ella, la pesca sortea distinto en cada corrida.
func set_seed(value: int) -> void:
	_rng.seed = value


func _ready() -> void:
	name = "Fishing"
	z_index = 30
	cfg = Progress.fish_cfg()
	_rng.randomize()
	_spot_it = Interactable.new()
	_spot_it.name = "FishSpot"
	_spot_it.verb = Interactable.Verb.FISH
	_spot_it.reach = 20.0
	_spot_it.bubble_offset = Vector2(0, -56)
	_spot_it.enabled = false
	_spot_it.used.connect(_begin)
	village.add_child(_spot_it)
	_hint = UiText.label("", UiText.SIZE, Color(1.0, 0.95, 0.8))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(260, 40)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.visible = false
	add_child(_hint)
	_result = UiText.label("", UiText.SIZE, Color(1.0, 0.92, 0.55))
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.size = Vector2(240, 40)
	_result.visible = false
	add_child(_result)
	_build_bigotes()


func player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


# --- Dónde se pesca ---

## Qué agua hay en ese punto: "muelle", "orilla", "arroyo", "estanque" o "" (no es agua abierta).
func spot_at(p: Vector2, from: Vector2) -> String:
	var c := Vector2i((p / 32.0).floor())
	if not "~n".contains(village._char(c)) or village._char(c) == "":
		return ""
	if village.secrets and village.secrets.pond_center != Vector2.INF and p.distance_to(village.secrets.pond_center) < 120.0:
		return "estanque" if bool(Progress.secrets.get("runas", false)) else ""
	var on_dock: bool = village._char(Vector2i((from / 32.0).floor())) == "m"
	if c.x < 36 and c.y > 38:
		return "muelle" if on_dock else "orilla"
	return "arroyo"


func _physics_process(_delta: float) -> void:
	var p: Player = player()
	if p == null:
		return
	# El lugar de pesca: frente al jugador, si tiene caña, mira al agua y está libre.
	if phase == Phase.IDLE:
		var ok: bool = Progress.best_rod() != "" and p.state == Player.State.FREE and Story.side_open()
		var target: Vector2 = p.global_position + p.facing * 30.0 + Vector2(0, -4)
		var s: String = spot_at(target, p.global_position) if ok else ""
		_spot_it.enabled = s != ""
		_spot_it.position = p.global_position + p.facing * 6.0
		spot = s
		_check_simon_scene(p)
	else:
		_spot_it.enabled = false


# --- Escena de Simón (la caña de bambú) ---

func _check_simon_scene(p: Player) -> void:
	# La pesca llega con el juego abierto (Story: después de la primera vuelta de la mazmorra).
	if not Story.side_open():
		return
	if Progress.rods.has("bambu") or bool(Progress.secrets.get("pesca_escena", false)):
		return
	if Progress.hour < 13.0 or Progress.hour >= 17.0:
		return
	if village._char(Vector2i((p.global_position / 32.0).floor())) != "m":
		return
	Progress.secrets["pesca_escena"] = true
	simon_scene.emit()


## Después del diálogo: la caña es tuya y la primera pesca es el tutorial (pica una mojarra).
func start_tutorial() -> void:
	if not Progress.rods.has("bambu"):
		Progress.rods.append("bambu")
	tutorial = true
	_show_hint("FISH_TUT_CAST")


# --- Minijuego ---

func _begin() -> void:
	var p: Player = player()
	if p == null or spot == "":
		return
	_look = p.facing
	p.start_fishing(_look)
	phase = Phase.CHARGE
	charge = 0.0
	_was_held = true
	if tutorial:
		_show_hint("FISH_TUT_CAST")


## Cuánto dura cada parte: para los tests (avanzar sin esperar) y para el juego.
func _process(delta: float) -> void:
	_t += delta
	_update_bigotes(delta)
	if phase == Phase.IDLE:
		queue_redraw()
		return
	var held: bool = Input.is_action_pressed(&"attack") or _held_override
	var pressed: bool = (held and not _was_held) or _press_override
	_press_override = false
	_was_held = held
	step(delta, held, pressed)
	queue_redraw()


var _held_override: bool = false
var _press_override: bool = false


## Un paso del minijuego con el botón mantenido (`held`) o recién apretado (`pressed`).
func step(delta: float, held: bool, pressed: bool) -> void:
	var p: Player = player()
	match phase:
		Phase.CHARGE:
			charge = minf(1.0, charge + delta / float(cfg["lanzar"]["carga_s"]))
			if not held:
				_cast(p)
		Phase.WAIT:
			_wait -= delta
			for i: int in _nibbles.size():
				if _nibbles[i] > 0.0:
					_nibbles[i] -= delta
			if pressed and not tutorial:
				_end(tr("FISH_TOO_SOON"))
				return
			if _wait <= 0.0:
				_bite()
		Phase.BITE:
			_bite_left -= delta
			if pressed:
				_start_reel()
			elif _bite_left <= 0.0:
				_end(tr("FISH_GOT_AWAY"))
		Phase.REEL:
			_reel(delta, held)
		Phase.SHOW:
			_show_t -= delta
			if _show_t <= 0.0:
				_finish_show()


func _cast(p: Player) -> void:
	var d: Array = cfg["lanzar"]["distancia"]
	var dist: float = lerpf(float(d[0]), float(d[1]), charge)
	bobber = p.global_position + _look * dist + Vector2(0, -2)
	# Si el corcho cae en tierra, se acorta hasta el agua.
	while spot_at(bobber, p.global_position) == "" and dist > float(d[0]):
		dist -= 6.0
		bobber = p.global_position + _look * dist + Vector2(0, -2)
	if spot_at(bobber, p.global_position) == "":
		_end(tr("FISH_NO_WATER"))
		return
	spot = spot_at(bobber, p.global_position)
	p.cast_swing()
	_pick_fish()
	var w: Array = cfg["espera"]["segundos"]
	_wait = _rng.randf_range(float(w[0]), float(w[1]))
	_nibbles.clear()
	var n: Array = cfg["espera"]["picaditas"]
	for i: int in _rng.randi_range(int(n[0]), int(n[1])):
		_nibbles.append(_rng.randf_range(0.6, _wait - 0.6))
	phase = Phase.WAIT
	if village.water_life:
		village.water_life.ripple(bobber, 7.0)
	if tutorial:
		_show_hint("FISH_TUT_WAIT")


## Qué pez pica: según el lugar, la hora y la distancia (lejos = más grande). Debajo del muelle, la moneda del día.
func _pick_fish() -> void:
	coin = false
	if tutorial:
		fish_id = "mojarra"
		fish_cm = 9
		return
	# La misión del Viejo Bigotes: de noche, desde el muelle, con la caña de Ramiro. Pica, pelea y corta la línea.
	if spot == "muelle" and Quests.wants_whiskers() and Progress.rods.has("ramiro") and Clock.night(Progress.hour, Clock.seals()) > 0.5:
		fish_id = "viejo_bigotes"
		fish_cm = 150
		return
	if spot == "muelle" and charge < 0.3 and int(Progress.secrets.get("monedas_dia", -1)) != Progress.day:
		coin = true
		fish_id = ""
		return
	var night: bool = Clock.night(Progress.hour, Clock.seals()) > 0.5
	var pool: Array = []
	var weights: Array = []
	for f: Dictionary in cfg["peces"]:
		if not (f["lugares"] as Array).has(spot):
			continue
		var h: String = f["hora"]
		if (h == "dia" and night) or (h == "noche" and not night):
			continue
		pool.append(f)
		weights.append(float(f["peso"]))
	if pool.is_empty():
		pool = [Progress.fish_def("mojarra")]
		weights = [1.0]
	var total: float = 0.0
	for w: float in weights:
		total += w
	var roll: float = _rng.randf() * total
	var pick: Dictionary = pool[0]
	for i: int in pool.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			pick = pool[i]
			break
	fish_id = pick["id"]
	var cm: Array = pick["cm"]
	fish_cm = int(round(lerpf(float(cm[0]), float(cm[1]), clampf(charge * 0.6 + _rng.randf() * 0.4, 0.0, 1.0))))


func _bite() -> void:
	phase = Phase.BITE
	var f: Dictionary = Progress.fish_def(fish_id)
	var pc: Dictionary = cfg["picada"]
	_bite_left = float(pc["ventana_tutorial"]) if tutorial else (float(pc["ventana_rara"]) if bool(f.get("raro", false)) else float(pc["ventana"]))
	Haptics.vibrate(220)
	if village.water_life:
		village.water_life.ripple(bobber, 10.0)
	if tutorial:
		_show_hint("FISH_TUT_BITE")


func _start_reel() -> void:
	phase = Phase.REEL
	var r: Dictionary = cfg["recoger"]
	progress = float(r["inicio"])
	indicator = 0.2
	zone = 0.5
	_zone_target = 0.5
	_zone_t = 0.0
	_reel_t = 0.0
	if tutorial:
		_show_hint("FISH_TUT_REEL")


func _zone_size() -> float:
	return float(cfg["canas"][Progress.best_rod()]["zona"]) if Progress.best_rod() != "" else 0.24


func _reel(delta: float, held: bool) -> void:
	var r: Dictionary = cfg["recoger"]
	_reel_t += delta
	indicator = clampf(indicator + (float(r["sube"]) if held else -float(r["baja"])) * delta, 0.0, 1.0)
	# La zona se mueve según el pez (tranquilo, nervioso o a tirones); la moneda no se mueve.
	var mode: String = "tranquilo" if coin else str(Progress.fish_def(fish_id).get("mueve", "tranquilo"))
	var m: Dictionary = cfg["zona"][mode]
	_zone_t -= delta
	if _zone_t <= 0.0:
		_zone_t = _rng.randf_range(0.5, 1.4) if mode != "nervioso" else _rng.randf_range(0.15, 0.4)
		_zone_target = _rng.randf_range(0.15, 0.85)
		if float(m["salto"]) > 0.0 and _rng.randf() < 0.5:
			zone = clampf(zone + (float(m["salto"]) if _rng.randf() < 0.5 else -float(m["salto"])), 0.1, 0.9)
	zone = move_toward(zone, _zone_target, float(m["vel"]) * delta)
	var inside: bool = absf(indicator - zone) <= _zone_size() / 2.0
	if fish_id == "viejo_bigotes" and progress >= 0.85:
		# Como hace treinta años: cuando parece que sale, corta la línea.
		Quests.on_whiskers()
		_end("")
		message.emit(tr("FISH_LINE_SNAP"))
		quest_moved.emit("bigotes")
		return
	progress += (float(r["llena"]) if inside else -float(r["vacia"])) * delta
	if progress >= 1.0 or (_reel_t >= float(r["tope_s"]) and progress >= 0.5):
		_land()
	elif progress <= 0.0 or _reel_t >= float(r["tope_s"]):
		_end(tr("FISH_ESCAPED"))


func _land() -> void:
	phase = Phase.SHOW
	_show_t = 1.8
	_fish_from = bobber
	if coin:
		Progress.secrets["monedas_dia"] = Progress.day
		var gold: int = int(cfg["monedas_muelle"]["oro"])
		Progress.banked += gold
		_show_result(tr("FISH_COIN") % gold, false)
		return
	var first: bool = Progress.add_fish(fish_id, fish_cm)
	caught.emit(fish_id, fish_cm, first)
	_show_result(Progress.fish_name(fish_id) + "  " + (tr("FISH_CM") % fish_cm), first)


func _show_result(text: String, first: bool) -> void:
	_result.text = text + ("\n" + tr("FISH_NEW") if first else "")
	_result.visible = true
	_hint.visible = false


func _finish_show() -> void:
	var was_tutorial: bool = tutorial and fish_id == "mojarra" and not coin
	_end("")
	if was_tutorial:
		tutorial = false
		tutorial_done.emit()


func _end(text: String) -> void:
	phase = Phase.IDLE
	_result.visible = false
	if not tutorial:
		_hint.visible = false
	var p: Player = player()
	if p:
		p.stop_fishing()
	if text != "":
		if tutorial:
			_show_hint("FISH_TUT_AGAIN")
		else:
			message.emit(text)


func _show_hint(key: String) -> void:
	_hint.text = tr(key)
	_hint.visible = true


# --- El Viejo Bigotes: de noche, una sombra enorme que pasa despacio bajo el muelle ---

func _build_bigotes() -> void:
	var dock: Node = village.get_node_or_null("Dock")
	if dock == null:
		return
	_bigotes = Sprite2D.new()
	_bigotes.name = "OldWhiskers"
	_bigotes.texture = SHEET
	_bigotes.region_enabled = true
	_bigotes.region_rect = Rect2(11 * 32, 0, 32, 16)
	_bigotes.scale = Vector2(2, 2)
	_bigotes.modulate = Color(0.0, 0.02, 0.05, 0.0)
	_bigotes.z_index = -46
	var planks: Node2D = dock.get_node_or_null("DockPlanks")
	_bigotes.position = (planks.global_position if planks else Vector2.ZERO) + Vector2(150, 80)
	add_child(_bigotes)


func bigotes_visible() -> bool:
	return _bigotes != null and _bigotes.modulate.a > 0.2


func _update_bigotes(delta: float) -> void:
	if _bigotes == null:
		return
	var night: float = Clock.night(Progress.hour, Clock.seals())
	_bigotes.modulate.a = move_toward(_bigotes.modulate.a, 0.45 * night, delta)
	_bigotes.position.x += sin(_t * 0.25) * 6.0 * delta
	_bigotes.flip_h = cos(_t * 0.25) < 0.0


# --- Dibujo: caña, línea, corcho, barra de fuerza, "!", arco de recoger y el pez que salta ---

func _draw() -> void:
	if phase == Phase.IDLE:
		return
	var p: Player = player()
	if p == null:
		return
	var origin: Vector2 = p.global_position - global_position
	var hand: Vector2 = origin + Vector2(10 * _side(), -20)
	var tip: Vector2 = hand + Vector2(16 * _side(), -14) if absf(_look.x) > 0.5 else hand + Vector2(4, -22 if _look.y < 0 else -6)
	_line(hand, tip, Color(0.62, 0.45, 0.25))
	_line(hand + Vector2(1, 0), tip + Vector2(1, 0), Color(0.42, 0.28, 0.16))
	var b: Vector2 = bobber - global_position
	match phase:
		Phase.CHARGE:
			var bar := Rect2(origin + Vector2(16, -44), Vector2(6, 30))
			draw_rect(bar.grow(1), OUT)
			draw_rect(bar, Color(0.15, 0.12, 0.1))
			var fill: float = round(30.0 * charge)
			draw_rect(Rect2(bar.position + Vector2(0, 30.0 - fill), Vector2(6, fill)), Color(0.95, 0.7, 0.25).lerp(Color(0.95, 0.35, 0.2), charge))
			draw_rect(Rect2(bar.position + Vector2(0, 30.0 - fill), Vector2(6, 1)), Color(1, 0.95, 0.7))
		Phase.WAIT, Phase.BITE, Phase.REEL:
			var dip: float = 0.0
			for n: float in _nibbles:
				if n > 0.0 and n < 0.25:
					dip = 1.0
			if phase == Phase.BITE:
				dip = 3.0
			var bob: Vector2 = b + Vector2(0, round(sin(_t * 2.6)) + dip)
			_line(tip, bob + Vector2(0, -2), Color(0.92, 0.92, 0.88, 0.75))
			draw_rect(Rect2(bob + Vector2(-2, -3), Vector2(4, 5)), OUT)
			draw_rect(Rect2(bob + Vector2(-1, -2), Vector2(2, 2)), Color(0.95, 0.95, 0.95))
			draw_rect(Rect2(bob + Vector2(-1, 0), Vector2(2, 1)), Color(0.85, 0.2, 0.2))
			if phase == Phase.BITE:
				_exclaim(origin + Vector2(0, -62))
			if phase == Phase.REEL:
				_reel_arc(origin + Vector2(30 * (-_side() if absf(_look.x) > 0.5 else 1.0), -30))
		Phase.SHOW:
			var k: float = 1.0 - _show_t / 1.8
			var pos: Vector2 = (b.lerp(origin + Vector2(0, -20), minf(1.0, k * 1.6))) - Vector2(0, sin(minf(1.0, k * 1.6) * PI) * 30.0)
			if coin:
				draw_circle(pos, 4.0, Color(0.95, 0.8, 0.3))
				draw_rect(Rect2(pos + Vector2(-1, -2), Vector2(2, 2)), Color(1, 1, 0.8))
			else:
				var idx: int = _fish_index(fish_id)
				draw_texture_rect_region(SHEET, Rect2(pos - Vector2(16, 8), Vector2(32, 16)), Rect2(idx * 32, 0, 32, 16))
			_result.position = (origin + global_position) - global_position + Vector2(-120, -96)
	if _hint.visible:
		_hint.position = origin + Vector2(-130, -110)


func _side() -> float:
	return -1.0 if _look.x < -0.5 else 1.0


func _fish_index(id: String) -> int:
	var list: Array = cfg["peces"]
	for i: int in list.size():
		if list[i]["id"] == id:
			return i
	return 0


func _line(a: Vector2, b: Vector2, c: Color) -> void:
	var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i: int in n + 1:
		draw_rect(Rect2(a.lerp(b, float(i) / maxf(1.0, float(n))).round(), Vector2.ONE), c)


func _exclaim(at: Vector2) -> void:
	var pulse: float = 1.0 + 0.15 * sin(_t * 30.0)
	var r := Rect2(at - Vector2(7, 9) * pulse, Vector2(14, 18) * pulse)
	draw_rect(r.grow(1), OUT)
	draw_rect(r, Color(1.0, 0.86, 0.3))
	draw_rect(Rect2(at + Vector2(-1, -6), Vector2(3, 8)), OUT)
	draw_rect(Rect2(at + Vector2(-1, 4), Vector2(3, 3)), OUT)


## El arco de recoger: la zona verde, el indicador y la barra de captura debajo.
func _reel_arc(c: Vector2) -> void:
	var rad: float = 22.0
	var to_a := func(v: float) -> float: return lerpf(PI, 0.0, v)
	for i: int in 41:
		var v: float = float(i) / 40.0
		var a: float = to_a.call(v)
		var pnt: Vector2 = c + Vector2(cos(a), -sin(a)) * rad
		var col := Color(0.15, 0.12, 0.1)
		if absf(v - zone) <= _zone_size() / 2.0:
			col = Color(0.35, 0.8, 0.35)
		draw_rect(Rect2(pnt.round() - Vector2(2, 2), Vector2(4, 4)), OUT)
		draw_rect(Rect2(pnt.round() - Vector2(1, 1), Vector2(2, 2)), col)
	var ia: float = to_a.call(indicator)
	var ip: Vector2 = c + Vector2(cos(ia), -sin(ia)) * rad
	_line(c, ip, Color(1.0, 0.95, 0.8))
	draw_rect(Rect2(ip.round() - Vector2(2, 2), Vector2(5, 5)), Color(1.0, 0.95, 0.8))
	var bar := Rect2(c + Vector2(-22, 6), Vector2(44, 5))
	draw_rect(bar.grow(1), OUT)
	draw_rect(bar, Color(0.15, 0.12, 0.1))
	draw_rect(Rect2(bar.position, Vector2(round(44.0 * clampf(progress, 0.0, 1.0)), 5)), Color(0.4, 0.75, 1.0))
