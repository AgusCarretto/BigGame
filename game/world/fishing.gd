class_name Fishing
extends Node2D
## La pesca (hito 6; docs/diseno/mundo.md, sección 9; valores en data/pesca.json). Un solo botón (el de ataque, que
## frente al agua dice "Pescar"):
## 1. cargar: mantener llena la barra de fuerza; al soltar, el corcho cae más cerca o más lejos (lejos = más grande);
## 2. esperar: el corcho flota y hace picaditas falsas;
## 3. picada: "!" sobre el personaje, el corcho se hunde y el celu vibra; hay que tocar a tiempo (0,5 s; 0,3 los raros);
## 4. recoger (R3.2, tensión): mantener acerca al pez y tensa la línea; soltar la afloja y el pez se aleja un poco. El
##    pez tira de a ratos (la línea tiembla un instante antes): si mantenés mientras tira, la tensión sube rápido; al
##    máximo, la línea se corta. Si el pez vuelve hasta donde cayó el corcho, se escapa. La caña se dobla con la
##    tensión y la línea va de floja (con panza) a recta y roja;
## 5. el pez sale saltando, con su nombre, su tamaño y "¡Nuevo!" la primera vez.
## Dónde (y con qué clima, R3.2: Weather): muelle (lago), orilla (peces chicos), arroyo (truchas) y el estanque escondido (raros); algunos solo de día o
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
## R3.2: un sonido (Main lo toca): el corcho al caer, la picada, el pez que tira, la línea que se corta.
signal sound(id: String, pitch: float)

enum Phase { IDLE, CHARGE, WAIT, BITE, REEL, SHOW }

const OUT: Color = Color(0.12, 0.08, 0.07)
const SPLASH_LIFE: float = 0.6
const LINE_SLACK: Color = Color(0.92, 0.92, 0.88, 0.75)
const LINE_TAUT: Color = Color(1.0, 0.35, 0.25, 0.95)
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
## R3.2: tensión de la línea (0 a 1; a 1 se corta) y qué tan cerca está el pez (0, donde cayó el corcho; 1, afuera).
var tension: float = 0.0
var progress: float = 0.0
## Tirón del pez: cuánto falta para el próximo, cuánto le queda al de ahora y el aviso (la línea tiembla).
var pulling: bool = false
var _pull_wait: float = 0.0
var _pull_left: float = 0.0
var _splash: Array = [] # [posición, edad]
var _t: float = 0.0
var _wait: float = 0.0
var _nibbles: Array[float] = []
var _bite_left: float = 0.0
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
	for sp: Array in _splash:
		sp[1] = float(sp[1]) + delta
	_splash = _splash.filter(func(sp: Array) -> bool: return float(sp[1]) < SPLASH_LIFE)
	if phase == Phase.IDLE:
		queue_redraw()
		return
	var held: bool = Input.is_action_pressed(&"action") or _held_override
	var pressed: bool = (held and not _was_held) or _press_override
	_press_override = false
	_was_held = held
	step(delta, held, pressed)
	reeling = phase == Phase.REEL or phase == Phase.SHOW
	queue_redraw()


## R3.2: si hay una pelea en curso (para el botón de acción: Recoger con el carrete; antes, Pescar con el anzuelo).
static var reeling: bool = false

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
	_splash_at(bobber, 1.0)
	sound.emit("pebble", 1.6)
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
		# R3.2: el clima del día cambia qué tan seguido sale cada pez.
		weights.append(float(f["peso"]) * float((f.get("clima", {}) as Dictionary).get(Weather.today(), 1.0)))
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
	sound.emit("hollow", 1.8)
	_splash_at(bobber, 0.6)
	if village.water_life:
		village.water_life.ripple(bobber, 10.0)
	if tutorial:
		_show_hint("FISH_TUT_BITE")


func _start_reel() -> void:
	phase = Phase.REEL
	reeling = true
	var r: Dictionary = cfg["recoger"]
	progress = float(r["inicio"])
	tension = 0.25
	pulling = false
	_pull_left = 0.0
	_pull_wait = _next_pull_wait() + 0.6
	_reel_t = 0.0
	if tutorial:
		_show_hint("FISH_TUT_REEL")


## R3.2: cuánto aguanta la caña (divide la tensión que sube).
func _grip() -> float:
	return float(cfg["canas"][Progress.best_rod()]["aguante"]) if Progress.best_rod() != "" else 1.0


func _pull_cfg() -> Dictionary:
	var mode: String = "tranquilo" if coin else str(Progress.fish_def(fish_id).get("mueve", "tranquilo"))
	return cfg["tirones"][mode]


func _next_pull_wait() -> float:
	var c: Array = _pull_cfg()["cada"]
	return _rng.randf_range(float(c[0]), float(c[1]))


## Si el pez está por tirar (la línea tiembla): los últimos "aviso" segundos antes del tirón.
func pull_warning() -> bool:
	return phase == Phase.REEL and not pulling and _pull_wait <= float(cfg["recoger"]["aviso"])


func _reel(delta: float, held: bool) -> void:
	var r: Dictionary = cfg["recoger"]
	_reel_t += delta
	# Los tirones del pez (la moneda no tira).
	if not coin:
		if pulling:
			_pull_left -= delta
			if _pull_left <= 0.0:
				pulling = false
				_pull_wait = _next_pull_wait()
		else:
			_pull_wait -= delta
			if _pull_wait <= 0.0:
				pulling = true
				var d: Array = _pull_cfg()["dura"]
				_pull_left = _rng.randf_range(float(d[0]), float(d[1]))
				sound.emit("swish", 0.7)
				_splash_at(_fish_pos(), 0.5)
				Haptics.vibrate(60)
	var force: float = float(_pull_cfg()["fuerza"]) * (float(cfg["tirones"]["raro"]) if bool(Progress.fish_def(fish_id).get("raro", false)) else 1.0)
	if held:
		tension += (float(r["sube"]) + (force if pulling else 0.0)) / _grip() * delta
		progress += float(r["recoge"]) * (0.25 if pulling else 1.0) * delta
	else:
		tension -= float(r["baja"]) * delta
		progress -= float(r["suelta"]) * delta
	if pulling:
		progress -= float(r["tiron_aleja"]) * delta
	tension = clampf(tension, 0.0, 1.0)
	if fish_id == "viejo_bigotes" and progress >= 0.85:
		# Como hace treinta años: cuando parece que sale, corta la línea.
		Quests.on_whiskers()
		_end("")
		message.emit(tr("FISH_LINE_SNAP"))
		quest_moved.emit("bigotes")
		return
	if tension >= 1.0:
		sound.emit("click", 0.6)
		Haptics.vibrate(120)
		_end(tr("FISH_LINE_BROKE"))
	elif progress >= 1.0:
		_land()
	elif progress <= 0.0 or _reel_t >= float(r["tope_s"]):
		_end(tr("FISH_ESCAPED"))


## Dónde está el pez durante la pelea: del corcho hacia la orilla, según cuánto lo acercaste.
func _fish_pos() -> Vector2:
	var p: Player = player()
	var shore: Vector2 = p.global_position + _look * 14.0 if p else bobber
	return bobber.lerp(shore, clampf(progress, 0.0, 1.0) * 0.8)


## R3.2: una salpicadura (gotas que saltan y caen) en ese punto del mundo.
func _splash_at(at: Vector2, size: float) -> void:
	_splash.append([at, 0.0, size])


func _land() -> void:
	phase = Phase.SHOW
	_show_t = 1.8
	_fish_from = _fish_pos()
	_splash_at(_fish_from, 1.3)
	sound.emit("pebble", 1.2)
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
	reeling = false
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
	for sp: Array in _splash:
		_draw_splash(Vector2(sp[0]) - global_position, float(sp[1]), float(sp[2]))
	if phase == Phase.IDLE:
		return
	var p: Player = player()
	if p == null:
		return
	var origin: Vector2 = p.global_position - global_position
	var hand: Vector2 = origin + Vector2(10 * _side(), -20)
	var tip: Vector2 = hand + Vector2(22 * _side(), -18) if absf(_look.x) > 0.5 else hand + Vector2(5, -28 if _look.y < 0 else -8)
	var b: Vector2 = bobber - global_position
	# R3.2: con la línea tensa, la caña se dobla hacia el pez (la punta baja y va hacia el agua).
	var bend: float = tension if phase == Phase.REEL else (0.35 if phase == Phase.BITE else 0.0)
	if bend > 0.0:
		var shake: float = (sin(_t * 70.0) * 1.0) if (pulling or pull_warning()) else 0.0
		tip = tip.lerp(hand + (b - hand).normalized() * 24.0, bend * 0.55) + Vector2(0, shake)
	_rod(hand, tip, bend)
	match phase:
		Phase.CHARGE:
			var bar := Rect2(_meter_at(origin) + Vector2(-3, -15), Vector2(6, 30))
			_frame(bar)
			var fill: float = round(30.0 * charge)
			var cc: Color = Color(0.95, 0.7, 0.25).lerp(Color(0.95, 0.35, 0.2), charge)
			draw_rect(Rect2(bar.position + Vector2(0, 30.0 - fill), Vector2(6, fill)), cc)
			draw_rect(Rect2(bar.position + Vector2(0, 30.0 - fill), Vector2(1, fill)), cc.lightened(0.3))
			draw_rect(Rect2(bar.position + Vector2(5, 30.0 - fill), Vector2(1, fill)), cc.darkened(0.3))
			draw_rect(Rect2(bar.position + Vector2(0, 30.0 - fill), Vector2(6, 1)), Color(1, 0.95, 0.7))
			# Marcas de cerca, medio y lejos.
			for m: int in [10, 20]:
				draw_rect(Rect2(bar.position + Vector2(-2, m), Vector2(2, 1)), OUT)
		Phase.WAIT, Phase.BITE, Phase.REEL:
			var dip: float = 0.0
			for n: float in _nibbles:
				if n > 0.0 and n < 0.25:
					dip = 1.0
			if phase == Phase.BITE:
				dip = 3.0
			var bob: Vector2 = b + Vector2(0, round(sin(_t * 2.6)) + dip)
			if phase == Phase.REEL:
				# El corcho va con el pez (se hunde y sacude cuando tira).
				bob = _fish_pos() - global_position + Vector2(round(sin(_t * 40.0)) if pulling else 0.0, 2.0 if pulling else 0.0)
			_fishing_line(tip, bob + Vector2(0, -2), tension if phase == Phase.REEL else 0.0)
			_bobber(bob.round(), phase == Phase.WAIT)
			if phase == Phase.REEL and int(_t * 8.0) % 2 == 0:
				# Estela del pez en el agua: dos rayitas detrás del corcho.
				var back: Vector2 = (b - bob).normalized() * 5.0
				draw_rect(Rect2((bob + back + Vector2(-3, 2)).round(), Vector2(2, 1)), Color(0.85, 0.95, 1.0, 0.7))
				draw_rect(Rect2((bob + back * 2.0 + Vector2(2, 2)).round(), Vector2(2, 1)), Color(0.85, 0.95, 1.0, 0.5))
			if phase == Phase.BITE:
				_exclaim(origin + Vector2(0, -62))
			if phase == Phase.REEL:
				_tension_meter(_meter_at(origin))
		Phase.SHOW:
			var k: float = 1.0 - _show_t / 1.8
			var from: Vector2 = _fish_from - global_position
			var pos: Vector2 = (from.lerp(origin + Vector2(0, -20), minf(1.0, k * 1.6))) - Vector2(0, sin(minf(1.0, k * 1.6) * PI) * 30.0)
			if k < 0.62:
				_fishing_line(tip, pos, 0.2)
			if coin:
				draw_circle(pos, 4.0, Color(0.95, 0.8, 0.3))
				draw_rect(Rect2(pos + Vector2(-1, -2), Vector2(2, 2)), Color(1, 1, 0.8))
			else:
				var idx: int = _fish_index(fish_id)
				# El pez se sacude mientras sale del agua.
				draw_set_transform(pos, sin(_t * 26.0) * 0.35 * (1.0 - k), Vector2.ONE)
				draw_texture_rect_region(SHEET, Rect2(Vector2(-16, -8), Vector2(32, 16)), Rect2(idx * 32, 0, 32, 16))
				draw_set_transform(Vector2.ZERO)
			_result.position = (origin + global_position) - global_position + Vector2(-120, -96)
	if _hint.visible:
		_hint.position = origin + Vector2(-130, -110)


## La caña: madera clara con su sombra; doblada, en dos tramos (el de la punta más inclinado).
func _rod(hand: Vector2, tip: Vector2, bend: float) -> void:
	var mid: Vector2 = hand.lerp(tip, 0.55) + (tip - hand).orthogonal().normalized() * bend * 4.0 * _side()
	var segs: Array = [[hand, mid], [mid, tip]]
	# Contorno oscuro de 1 px abajo y a la derecha, la madera y una veta clara arriba (luz arriba a la izquierda).
	for seg: Array in segs:
		_line(Vector2(seg[0]) + Vector2(1, 1), Vector2(seg[1]) + Vector2(1, 1), Color(0.2, 0.12, 0.07))
	for seg: Array in segs:
		_line(Vector2(seg[0]) + Vector2(1, 0), Vector2(seg[1]) + Vector2(1, 0), Color(0.5, 0.34, 0.18))
		_line(seg[0], seg[1], Color(0.78, 0.6, 0.34))
	# El mango (corcho oscuro) y el reel.
	var dir: Vector2 = (mid - hand).normalized()
	_line(hand - dir * 2.0, hand + dir * 4.0, Color(0.36, 0.2, 0.1))
	draw_rect(Rect2((hand + dir * 2.0 + Vector2(-1, 1)).round(), Vector2(3, 3)), Color(0.2, 0.12, 0.07))
	draw_rect(Rect2((hand + dir * 2.0 + Vector2(0, 2)).round(), Vector2(1, 1)), Color(0.75, 0.75, 0.7))
	# La punta: un anillito claro.
	draw_rect(Rect2(tip.round() + Vector2(0, -1), Vector2.ONE), Color(0.95, 0.9, 0.75))


## R3.2: dónde van las barras (carga y tensión): al costado del cuerpo, del lado de tierra, a la altura del pecho.
## Así no se enciman con el texto de arriba ni con el corcho.
func _meter_at(origin: Vector2) -> Vector2:
	if absf(_look.x) > 0.5:
		return origin + Vector2(-_side() * 26.0, -20)
	return origin + Vector2(26.0, -20)


## Marco de las barras: contorno, fondo con un brillo arriba y sombra abajo.
func _frame(r: Rect2) -> void:
	draw_rect(r.grow(1), OUT)
	draw_rect(r, Color(0.17, 0.13, 0.11))
	draw_rect(Rect2(r.position + Vector2(-1, -2), Vector2(r.size.x + 2, 1)), Color(0.55, 0.45, 0.35))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y + 1), Vector2(r.size.x + 2, 1)), Color(0, 0, 0, 0.35))


## El corcho: rojo arriba con brillo, blanco abajo, contorno, y la línea de agua alrededor. Esperando, deja
## onditas cada tanto.
func _bobber(at: Vector2, waiting: bool) -> void:
	draw_rect(Rect2(at + Vector2(-4, 1), Vector2(8, 1)), Color(0.85, 0.95, 1.0, 0.55))
	draw_rect(Rect2(at + Vector2(-2, -5), Vector2(5, 7)), OUT)
	draw_rect(Rect2(at + Vector2(-1, -4), Vector2(3, 3)), Color(0.88, 0.22, 0.18))
	draw_rect(Rect2(at + Vector2(-1, -4), Vector2(1, 1)), Color(1, 0.7, 0.6))
	draw_rect(Rect2(at + Vector2(-1, -1), Vector2(3, 2)), Color(0.96, 0.95, 0.9))
	draw_rect(Rect2(at + Vector2(1, -1), Vector2(1, 2)), Color(0.72, 0.72, 0.7))
	draw_rect(Rect2(at + Vector2(0, -6), Vector2(1, 1)), OUT)
	if waiting:
		var k: float = fmod(_t, 1.6) / 1.6
		var r: float = 4.0 + k * 6.0
		for i: int in 14:
			var ang: float = TAU * i / 14.0
			draw_rect(Rect2((at + Vector2(cos(ang) * r, 1.0 + sin(ang) * r * 0.4)).round(), Vector2.ONE), Color(0.85, 0.95, 1.0, 0.5 * (1.0 - k)))


## La línea: floja tiene panza (cuelga hacia abajo); tensa, va recta y se pone roja cerca de cortarse.
func _fishing_line(a: Vector2, b: Vector2, t: float) -> void:
	var sag: float = (1.0 - clampf(t, 0.0, 1.0)) * minf(14.0, a.distance_to(b) * 0.18)
	var col: Color = LINE_SLACK.lerp(LINE_TAUT, clampf((t - 0.55) / 0.45, 0.0, 1.0))
	var n: int = 10
	var prev: Vector2 = a
	for i: int in range(1, n + 1):
		var k: float = float(i) / n
		var pt: Vector2 = a.lerp(b, k) + Vector2(0, sin(k * PI) * sag)
		_line(prev.round() + Vector2(0, 1), pt.round() + Vector2(0, 1), Color(0.05, 0.1, 0.15, 0.35))
		_line(prev.round(), pt.round(), col)
		prev = pt


## Gotas de una salpicadura: un anillo que se abre y unas gotas que saltan y caen.
func _draw_splash(at: Vector2, age: float, size: float) -> void:
	var k: float = age / SPLASH_LIFE
	var a: float = 1.0 - k
	var ring: float = (3.0 + k * 9.0) * size
	for i: int in 12:
		var ang: float = TAU * i / 12.0
		draw_rect(Rect2((at + Vector2(cos(ang) * ring, sin(ang) * ring * 0.45)).round(), Vector2.ONE), Color(0.85, 0.95, 1.0, a * 0.8))
	for i: int in 5:
		var dx: float = (float(i) - 2.0) * 3.0 * size
		var h: float = sin(minf(1.0, k * 1.4) * PI) * (6.0 + absf(dx)) * size
		draw_rect(Rect2((at + Vector2(dx * (0.6 + k), -h)).round(), Vector2(1, 2)), Color(0.9, 0.97, 1.0, a))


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


## R3.2: la tensión de la línea: una barra vertical (verde, amarilla, roja arriba) con una marca de peligro, y debajo
## qué tan cerca está el pez. Mientras el pez avisa o tira, la barra tiembla y el borde se pone rojo.
func _tension_meter(c: Vector2) -> void:
	var shake: Vector2 = Vector2(round(sin(_t * 60.0)), 0) if (pulling or pull_warning()) else Vector2.ZERO
	var bar := Rect2(c + shake + Vector2(-4, -18), Vector2(8, 36))
	_frame(bar)
	if pulling:
		draw_rect(bar.grow(2), Color(0.95, 0.3, 0.2, 0.8), false, 1.0)
	# Zonas de fondo: tranquila abajo, cuidado al medio, peligro arriba (con rayitas).
	draw_rect(Rect2(bar.position + Vector2(0, 9), Vector2(8, 11)), Color(0.3, 0.24, 0.1))
	draw_rect(Rect2(bar.position, Vector2(8, 9)), Color(0.45, 0.12, 0.1))
	for i: int in 4:
		draw_rect(Rect2(bar.position + Vector2(i * 2, (i % 2) * 4 + 2), Vector2(1, 3)), Color(0.6, 0.18, 0.14))
	var fill: float = round(36.0 * tension)
	var col: Color = Color(0.4, 0.85, 0.4).lerp(Color(0.95, 0.8, 0.25), clampf(tension * 1.6, 0.0, 1.0)).lerp(Color(0.95, 0.3, 0.2), clampf((tension - 0.65) * 3.0, 0.0, 1.0))
	draw_rect(Rect2(bar.position + Vector2(0, 36.0 - fill), Vector2(8, fill)), col)
	draw_rect(Rect2(bar.position + Vector2(0, 36.0 - fill), Vector2(1, fill)), col.lightened(0.3))
	draw_rect(Rect2(bar.position + Vector2(7, 36.0 - fill), Vector2(1, fill)), col.darkened(0.3))
	draw_rect(Rect2(bar.position + Vector2(0, 36.0 - fill), Vector2(8, 1)), Color(1, 1, 0.9, 0.8))
	# Qué tan cerca está el pez: una barrita; el pez avanza hacia la derecha a medida que lo acercás.
	var dist := Rect2(c + Vector2(-12, 22), Vector2(24, 4))
	_frame(dist)
	var pr: float = clampf(progress, 0.0, 1.0)
	draw_rect(Rect2(dist.position, Vector2(round(24.0 * pr), 4)), Color(0.3, 0.6, 0.9))
	draw_rect(Rect2(dist.position, Vector2(round(24.0 * pr), 1)), Color(0.6, 0.85, 1.0))
	var fx: Vector2 = (dist.position + Vector2(round(24.0 * pr), 2)).round()
	draw_rect(Rect2(fx + Vector2(-2, -2), Vector2(4, 3)), OUT)
	draw_rect(Rect2(fx + Vector2(-1, -1), Vector2(2, 1)), Color(0.85, 0.9, 0.95))
	draw_rect(Rect2(fx + Vector2(2, -2), Vector2(1, 3)), OUT)
