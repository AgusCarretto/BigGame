class_name StoryDirector
extends Node
## Arma el primer día y el primer regreso (historia.md §11.2 a §11.6) sobre las etapas de Story:
##  - plaza: Simón te espera en la puerta y camina con vos hasta la plaza;
##  - murcielago: cerca de la fuente baja un murciélago (primera pelea: atacar y esquivar, con Simón gritando);
##  - leyenda: Elías llega a la fuente; hablarle cuenta la leyenda (§11.3, con la frase n.º 1);
##  - a_la_boca / brujula: Simón te lleva por el camino del norte y en la boca te da la Brújula de Alma (§11.4);
##  - piso1 → volviste: al volver la primera vez, Simón te espera (§11.5);
##  - contale: Elías y "las puertas" (§11.6, frase n.º 2); después, el juego abierto (Story.side_open).
## También pone al día el HUD ("Ahora:" y la aguja de la brújula) y avisa cuando cambia el objetivo.
## R3.11b: el objetivo es uno solo, arriba a la izquierda; el del centro es un aviso breve que sale solo cuando el
## texto cambia (de etapa, de piso o después del Rey), nunca para repetir el mismo.
## Los valores están en data/historia.json.

const TICK: float = 0.1
## Lo que queda entero el aviso "Ahora:" del centro (después se apaga en 0,4 s).
const NOW_HOLD: float = 1.1

var main: Main
var simon: Villager
var elias: Villager
var bat: Enemy
var _cfg: Dictionary
var _t: float = 0.0
var _busy: bool = false
var _stage: String = ""
var _walk_line_said: bool = false
var _altar_line_said: bool = false
var _elias_arrived: bool = false
## Si el último lugar armado fue un piso de la mazmorra (para reaccionar al volver).
var _was_below: bool = false
## Al volver, el primer vecino que se cruce comenta algo.
var _pending_return: bool = false
## El último objetivo avisado: el aviso del centro sale solo si Story.now_text() es otro.
var _announced: String = ""
var _announced_locale: String = ""


func setup(m: Main) -> void:
	main = m
	_cfg = Story.data()
	_stage = Story.stage()
	_announced = Story.now_text()
	_announced_locale = TranslationServer.get_locale()


# --- Lo que pide Main ---

## Se armó un lugar nuevo (después de Main._build).
func on_place_built() -> void:
	simon = null
	elias = null
	bat = null
	_busy = false
	var came_up: bool = _was_below
	_was_below = main.room is DungeonFloor
	_pending_return = false
	if main.room is DungeonFloor:
		if Story.stage() == "bajar":
			_advance("piso1")
		return
	if not (main.room is Village):
		return
	var v: Village = main.room as Village
	# La gente (Townsfolk) se arma un par de cuadros después de la aldea.
	var guard: int = 0
	while is_instance_valid(v) and not v.people_ready() and guard < 30:
		guard += 1
		await get_tree().physics_frame
	if not is_instance_valid(v) or v != main.room or not v.people_ready():
		return
	# Al salir de la mazmorra la primera vez, Simón está esperando.
	if Story.stage() in ["piso1", "fondo"] and Progress.deepest > 0:
		_advance("volviste")
	# M5.4b: la primera vuelta después del Rey: esa noche, la fiesta (historia.md §11.11).
	if Story.stage() == Story.FREE and int(Progress.story.get("rey", 0)) == 1:
		_party()
		_refresh_hud()
		return
	var p: Vector2 = main.player.global_position
	match Story.stage():
		"despertar", "plaza":
			_advance("plaza")
			simon = _spawn("simon", p + Vector2(30, 8))
			simon.bubble().say(tr("STORY_SIMON_DOOR"), 3.5)
		"murcielago":
			simon = _spawn("simon", p + Vector2(-30, 8))
			_start_bat()
		"leyenda":
			simon = _spawn("simon", meeting_point() + Vector2(-40, 6))
			simon.stop(Vector2.RIGHT)
			elias = _spawn("anciano", meeting_point())
			elias.stop(Vector2.DOWN)
			_elias_arrived = true
		"a_la_boca":
			simon = _spawn("simon", p + Vector2(30, -8))
		"brujula":
			simon = _spawn("simon", _mouth_front() + Vector2(-34, 4))
			simon.stop(Vector2.RIGHT)
		"volviste":
			simon = _spawn("simon", p + Vector2(60, 20))
		"libre", "contale":
			if came_up:
				_pending_return = true
	if simon:
		simon.speed_scale = float(_cfg["simon"]["velocidad"])
	_refresh_hud()


## Las vueltas siguientes (R2.1): el primer vecino que el jugador cruza comenta algo.
func _return_reaction(v: Village) -> void:
	var radius: float = float(_cfg["vuelta"]["radio"])
	for who: Villager in v.townsfolk.people.values():
		if who.global_position.distance_to(main.player.global_position) < radius:
			var keys: Array = _cfg["vuelta"]["frases"]
			who.bubble().say(Story.tr_key(str(keys[randi() % keys.size()])), 3.5)
			_pending_return = false
			return


## R2.5: vencido el Capitán en la primera bajada, el "Ahora:" pasa a "volvé a contarlo" (etapa fondo), cuando el cartel
## de victoria ya se fue.
func on_captain_defeated() -> void:
	if Story.stage() != "piso1":
		return
	var wait: float = float(_cfg.get("capitan", {}).get("espera", 3.2))
	await get_tree().create_timer(wait, true, false, true).timeout
	if is_instance_valid(main) and Story.stage() == "piso1":
		_advance("fondo")
		main.save()


## Hablar con un NPC: si la historia tiene algo con él, lo cuenta acá y devuelve true.
func talk(id: String) -> bool:
	if id == "anciano" and Story.stage() == Story.FREE and int(Progress.story.get("rey", 0)) == 2:
		_king_elias()
		return true
	match [id, Story.stage()]:
		["anciano", "leyenda"]:
			_legend()
			return true
		["anciano", "contale"]:
			_doors()
			return true
		["simon", "brujula"], ["simon", "a_la_boca"]:
			_compass()
			return true
		["simon", "volviste"]:
			_welcome_back()
			return true
	return false


## El saludo de Elías según el avance (nada de "contame qué encontraste" si nunca bajaste).
func elder_hello() -> String:
	var s: String = Story.stage()
	if s in ["despertar", "plaza", "murcielago"]:
		return Story.tr_key("HELLO_ELDER_EARLY")
	if s in ["a_la_boca", "brujula", "bajar", "piso1", "fondo", "volviste"]:
		return Story.tr_key("HELLO_ELDER_BUSY")
	return ""


## Elías como pista: "¿Y ahora qué?".
func elder_hint() -> String:
	return tr("ELIAS_HINT") % Story.now_text()


## La boca de la mazmorra: antes de la brújula no se baja (salvo que Simón ya te haya traído: la escena salta acá).
## Devuelve true si la historia se ocupó (Main no baja).
func on_entrance() -> bool:
	match Story.stage():
		"a_la_boca", "brujula":
			if simon == null or not is_instance_valid(simon):
				simon = _spawn("simon", main.player.global_position + Vector2(-34, 6))
			_compass()
			return true
		"despertar", "plaza", "murcielago", "leyenda":
			main.dialog.open("", "", tr("STORY_MOUTH_WAIT"), [{"text": tr("SECRET_OK"), "action": Callable()}])
			return true
	return false


## Para el recorrido y la brújula: dónde queda el objetivo de ahora (Vector2.INF si no hay o no se ve acá).
func target_position() -> Vector2:
	if not (main.room is Village):
		return Vector2.INF
	var t: String = Story.target()
	match t:
		"plaza":
			return meeting_point() + Vector2(0, 40)
		"boca":
			return _mouth_front()
		"murcielago":
			return bat.global_position if is_instance_valid(bat) else Vector2.INF
	if t.begins_with("npc:"):
		var id: String = t.get_slice(":", 1)
		var v: Village = main.room as Village
		var who: Villager = v.townsfolk.person(id) if v.townsfolk else null
		if who:
			return who.global_position
		var where: String = Townsfolk.where(id, Progress.hour)
		if where != "aldea" and where != "":
			return v.place_door(where)
	return Vector2.INF


# --- Cada cuadro ---

## R3.7b: si hay una escena de la historia en curso (Main no la interrumpe con avisos).
func busy() -> bool:
	return _busy


func _process(delta: float) -> void:
	if main == null or get_tree().paused:
		return
	_t += delta
	if _t < TICK:
		return
	_t = 0.0
	if Story.stage() != _stage:
		_on_stage_changed()
	_refresh_hud()
	if not (main.room is Village) or _busy or main.dialog.is_open() or not is_instance_valid(main.player):
		return
	if _pending_return and (main.room as Village).townsfolk:
		_return_reaction(main.room as Village)
	var p: Vector2 = main.player.global_position
	match Story.stage():
		"plaza":
			_follow(p)
			if p.distance_to(meeting_point()) < float(_cfg["murcielago"]["radio"]):
				_advance("murcielago")
				_start_bat()
		"murcielago":
			_follow(p, 70.0)
			if bat == null or not is_instance_valid(bat) or bat.get_health().is_dead():
				_bat_done()
		"a_la_boca":
			_lead(p)
		"brujula":
			if is_instance_valid(simon) and p.distance_to(simon.global_position) < 60.0:
				_compass()
		"volviste":
			if is_instance_valid(simon):
				if p.distance_to(simon.global_position) > 34.0:
					_walk_to(simon, p + (simon.global_position - p).normalized() * 26.0)
				else:
					_welcome_back()


func _on_stage_changed() -> void:
	_stage = Story.stage()
	if is_instance_valid(main.player):
		main.player.hp_floor = int(_cfg["murcielago"]["vida_minima"]) if _stage == "murcielago" else 0
	_refresh_hud()


func _now_toast() -> void:
	if not is_instance_valid(main) or main.dialog.is_open():
		return
	if Story.now_text() != "":
		main.toast.show_text(tr("NOW_LABEL") % Story.now_text(), Color(1.0, 0.88, 0.5), true, NOW_HOLD)


func _refresh_hud() -> void:
	var now: String = Story.now_text()
	if TranslationServer.get_locale() != _announced_locale:
		# Cambiar el idioma no es un objetivo nuevo.
		_announced_locale = TranslationServer.get_locale()
		_announced = now
	if now != _announced:
		_announced = now
		main.hud.flash_goal()
		# El aviso espera un momento: si en seguida empieza una escena, el diálogo ya dice qué pasa.
		get_tree().create_timer(0.15, true, false, true).timeout.connect(_now_toast)
	main.hud.set_goal(Story.now_text(true))
	var show: bool = Story.has_compass() and main.room is Village
	var to: Vector2 = target_position() if show else Vector2.INF
	if to == Vector2.INF or not is_instance_valid(main.player):
		main.hud.set_compass(false, 0.0)
	else:
		main.hud.set_compass(true, (to - main.player.global_position).angle())


# --- Simón ---

func _spawn(id: String, at: Vector2) -> Villager:
	var v: Village = main.room as Village
	var who: Villager = v.townsfolk.spawn(id, at)
	who.routine = "guiado"
	return who


## Camina al lado del jugador (un poco atrás).
func _follow(p: Vector2, gap: float = -1.0) -> void:
	if not is_instance_valid(simon):
		return
	var keep: float = float(_cfg["simon"]["distancia"]) if gap < 0.0 else gap
	var d: float = simon.global_position.distance_to(p)
	if d > keep + 24.0:
		var behind: Vector2 = p - main.player.facing * keep * 0.8 + Vector2(-12, 4)
		_walk_to(simon, behind)
	elif d < keep and simon.is_traveling():
		simon.stop((p - simon.global_position).normalized())


## Va adelante hasta la boca; espera si el jugador queda lejos.
func _lead(p: Vector2) -> void:
	if not is_instance_valid(simon):
		return
	var mouth: Vector2 = _mouth_front() + Vector2(-34, 4)
	if simon.global_position.distance_to(mouth) < 8.0:
		simon.stop((p - simon.global_position).normalized())
		_advance("brujula")
		return
	var far: float = float(_cfg["simon"]["espera_lejos"])
	if simon.global_position.distance_to(p) > far:
		if simon.is_traveling():
			simon.stop((p - simon.global_position).normalized())
		return
	if not simon.is_traveling():
		_walk_to(simon, mouth)
	if not _walk_line_said and simon.global_position.distance_to(_mouth_front()) < simon.global_position.distance_to(meeting_point()):
		_walk_line_said = true
		simon.bubble().say(tr(str(_cfg["simon"]["frase_camino"])), 4.0)
	# R3.12c: al pasar por el letrero, cuenta del altar.
	var trail: Node2D = (main.room as Village).find_child("AltarSign", true, false)
	if not _altar_line_said and trail != null and simon.global_position.distance_to(trail.global_position) < 120.0:
		_altar_line_said = true
		simon.bubble().say(tr("STORY_ALTAR_SIMON"), 4.5)


func _walk_to(who: Villager, to: Vector2) -> void:
	var v: Village = main.room as Village
	var path: PackedVector2Array = v.path(who.global_position, to)
	if path.is_empty():
		path = PackedVector2Array([to])
	who.walk(path, "quieto", (main.player.global_position - to).normalized())


# --- El murciélago de la plaza ---

func _start_bat() -> void:
	var c: Dictionary = _cfg["murcielago"]
	var from: Vector2 = main.player.global_position + Vector2(c["desde"][0], c["desde"][1])
	bat = main.spawn_enemy("M", from)
	if bat == null:
		return
	bat.cfg = bat.cfg.duplicate()
	bat.cfg["damage"] = int(c["dano"])
	bat.cfg["sight"] = 600
	bat.set("state", 1) # despierto (Bat.State.HOVER)
	if is_instance_valid(simon):
		simon.bubble().say(tr("STORY_BAT_SIMON_1"), 1.6)
		get_tree().create_timer(1.8).timeout.connect(func() -> void:
			if is_instance_valid(simon) and Story.stage() == "murcielago":
				simon.bubble().say(tr("STORY_BAT_SIMON_2"), 3.0))
	# R3.7c: el dash todavía no existe (se aprende en el piso 3): solo la espada.
	main.controls.hint([&"attack"])
	main.toast.show_text(tr("STORY_BAT_HINT"), Color(1.0, 0.88, 0.5))
	# La primera pelea no te puede matar (ni dejarte con muy poca vida).
	main.player.hp_floor = int(c["vida_minima"])
	main.sfx("hurt", 1.8)


func _bat_done() -> void:
	main.controls.hint([])
	if is_instance_valid(simon):
		simon.bubble().say(tr("STORY_BAT_SIMON_3"), 2.5)
	_advance("leyenda")
	# Elías llega a la fuente.
	var front: Vector2 = meeting_point()
	var e: Dictionary = _cfg["elias"]
	elias = _spawn("anciano", front + Vector2(e["desde"][0], e["desde"][1]))
	elias.speed_scale = 2.0
	_elias_arrived = false
	elias.arrived.connect(func() -> void:
		_elias_arrived = true
		if is_instance_valid(elias):
			elias.stop(Vector2.DOWN)
			elias.bubble().say(tr("STORY_ELIAS_ARRIVE"), 3.0), CONNECT_ONE_SHOT)
	_walk_to(elias, front)
	if is_instance_valid(simon):
		_walk_to(simon, front + Vector2(-40, 6))


# --- Escenas ---

## Una escena: líneas [quién, clave]; los textos siguen el cuerpo elegido (Story.tr_key). Al final, `done`.
func _scene(lines: Array, done: Callable, i: int = 0) -> void:
	if i >= lines.size():
		_busy = false
		if done.is_valid():
			done.call()
		return
	_busy = true
	var who: String = lines[i][0]
	var npc: Dictionary = main.npc_data(who)
	var text: String = Story.tr_key(str(lines[i][1]))
	if text.contains("%s"):
		text = text % Progress.display_name()
	main.sfx("talk")
	var next_text: String = tr("WAKE_NEXT") if i < lines.size() - 1 else tr("SECRET_OK")
	main.dialog.open(tr(str(npc.get("nombre", who))), str(npc.get("personaje", "")), text, [{"text": next_text, "action": _scene.bind(lines, done, i + 1)}])


## §11.3: la leyenda, junto a la fuente, con la respuesta del jugador.
func _legend() -> void:
	if is_instance_valid(simon):
		simon.stop((main.player.global_position - simon.global_position).normalized())
	var lines: Array = []
	for n: int in range(1, 7):
		lines.append(["anciano", "STORY_Z1_%02d" % n])
	_scene(lines, func() -> void:
		_busy = true
		var npc: Dictionary = main.npc_data("anciano")
		main.dialog.open(tr(str(npc["nombre"])), str(npc["personaje"]), Story.tr_key("STORY_Z1_07"), [
			{"text": tr("STORY_ANS_GO"), "action": func() -> void: _scene([["anciano", "STORY_Z1_GO"], ["simon", "STORY_Z1_09"]], _to_mouth)},
			{"text": tr("STORY_ANS_DOUBT"), "action": func() -> void: _scene([["anciano", "STORY_Z1_08"], ["anciano", "STORY_Z1_GO"], ["simon", "STORY_Z1_09"]], _to_mouth)},
		]))


func _to_mouth() -> void:
	_advance("a_la_boca")
	main.save()


## §11.4: la brújula, en la boca.
func _compass() -> void:
	if is_instance_valid(simon):
		simon.stop((main.player.global_position - simon.global_position).normalized())
	_advance("brujula")
	_scene([["simon", "STORY_Z1_10"], ["simon", "STORY_Z1_11"], ["simon", "STORY_Z1_12"], ["simon", "STORY_Z1_13"], ["simon", "STORY_Z1_14"]], func() -> void:
		_advance("bajar")
		main.sfx("levelup")
		main.toast.show_text(tr("STORY_COMPASS_GOT"), Color(1.0, 0.85, 0.35))
		main.save())


## §11.5: el primer regreso.
func _welcome_back() -> void:
	if is_instance_valid(simon):
		simon.stop((main.player.global_position - simon.global_position).normalized())
	_scene([["simon", "STORY_Z1_15"], ["simon", "STORY_Z1_16"], ["simon", "STORY_Z1_17"]], func() -> void:
		_advance("contale")
		main.save())


## §11.6: las puertas, y la aldea se abre (presentación gradual).
func _doors() -> void:
	_scene([["anciano", "STORY_Z1_18"], ["anciano", "STORY_Z1_19"], ["anciano", "STORY_Z1_20"]], func() -> void:
		_advance(Story.FREE)
		main.sfx("levelup")
		main.toast.show_text(tr("STORY_UNLOCKED"), Color(1.0, 0.85, 0.35))
		main.save())


## M5.4b, la vuelta después del Rey (historia.md §11.11): se hace de noche y, en la posada El Farol, la fiesta: Bruno
## canta, Leo hace del Rey con una olla, Clara festeja el silencio de la cueva, Simón brinda y, más tarde, afuera, dice
## lo que no le dice a nadie. Después, el "Ahora:" apunta a Elías.
func _party() -> void:
	_busy = true
	await get_tree().create_timer(1.0, true, false, true).timeout
	if not is_instance_valid(main) or not (main.room is Village) or int(Progress.story.get("rey", 0)) != 1:
		_busy = false
		return
	# Un corte: la pantalla se oscurece (la escena pasa en la posada, esa noche) y vuelve con la aldea de noche.
	var veil := CanvasLayer.new()
	veil.layer = 11
	main.add_child(veil)
	var card := ColorRect.new()
	card.color = Color(0.04, 0.03, 0.05, 0.0)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(card)
	var t := card.create_tween().set_ignore_time_scale(true)
	t.tween_property(card, "color:a", 0.93, 0.6)
	await t.finished
	# "Esa noche": si todavía es de día, el reloj salta a la noche.
	if Progress.hour >= float(Clock.cfg()["amanecer"]) and Progress.hour < 21.0:
		Clock.set_hour(21.0)
	main.sfx("levelup", 0.7)
	_scene([["", "STORY_KING_PARTY_1"], ["", "STORY_KING_PARTY_2"], ["aldeana", "STORY_KING_PARTY_3"], ["simon", "STORY_KING_PARTY_4"], ["", "STORY_KING_PARTY_5"], ["simon", "STORY_KING_PARTY_6"]], func() -> void:
		Progress.story["rey"] = 2
		var back := card.create_tween().set_ignore_time_scale(true)
		back.tween_property(card, "color:a", 0.0, 0.8)
		back.tween_callback(veil.queue_free)
		_on_stage_changed()
		main.save())


## M5.4b (PROPUESTA, docs/decisiones-m5.md): Elías, al otro día. Lo que cree de buena fe (los que velan abajo caen ante
## tu mano) y el favor que abre "La flor de luna" (la misión ya existía; ahí está su frase de Marta, §7 #3).
func _king_elias() -> void:
	_scene([["anciano", "STORY_KING_ELIAS_1"], ["anciano", "STORY_KING_ELIAS_2"], ["anciano", "STORY_KING_ELIAS_3"], ["anciano", "Q_MOON_INTRO_1"], ["anciano", "Q_MOON_INTRO_2"]], func() -> void:
		Progress.story["rey"] = 3
		if Quests.start("flor"):
			main.toast.show_text(tr("Q_STARTED") % tr(str(Quests.def("flor")["titulo"])))
		_on_stage_changed()
		main.save())


func _advance(id: String) -> void:
	if Story.set_stage(id):
		_on_stage_changed()


# --- Lugares ---

## Dónde es el encuentro del primer día: junto a la fuente (R3.12c: la estatua pasó a ser el altar del bosque).
func meeting_point() -> Vector2:
	var v: Village = main.room as Village
	if v == null:
		return Vector2.ZERO
	var f: Dictionary = _cfg["elias"]
	return v.plaza_spawn() + Vector2(f["frente"][0], f["frente"][1])


func _mouth_front() -> Vector2:
	var v: Village = main.room as Village
	var e: Node2D = v.find_child("DungeonEntrance", true, false) if v else null
	return (e.global_position + Vector2(0, 30)) if e else Vector2.INF
