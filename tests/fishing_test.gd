extends "res://tests/test_base.gd"
## @lento
## La pesca (hito 6, data/pesca.json): datos, dónde se pesca, el minijuego de punta a punta (cargar, esperar, picada,
## recoger, el pez sale), la moneda del muelle, los peces de día y de noche, Ramiro, el gato, el registro, la escena
## de Simón con el tutorial y el Viejo Bigotes.


func _initialize() -> void:
	var cfg: Dictionary = Progress.fish_cfg()
	_section("datos")
	var list: Array = cfg["peces"]
	_check_eq(list.size(), 12, "12 peces")
	_check_eq((load("res://assets/propio/peces.png") as Texture2D).get_width(), 12 * 32, "dibujados (uno por cuadro de 32)")
	var spots: Dictionary = {}
	for f: Dictionary in list:
		for l: String in f["lugares"]:
			spots[l] = int(spots.get(l, 0)) + 1
		_check(not Progress.fish_name(str(f["id"])).begins_with("FISH"), "nombre de %s" % f["id"])
	_check(spots.has("muelle") and spots.has("orilla") and spots.has("arroyo") and spots.has("estanque"), "muelle, orilla, arroyo y estanque %s" % [spots])
	var w: Array = cfg["espera"]["segundos"]
	var worst: float = float(cfg["lanzar"]["carga_s"]) + float(w[1]) + float(cfg["picada"]["ventana"]) + float(cfg["recoger"]["tope_s"])
	var best: float = 0.2 + float(w[0]) + 0.1 + (1.0 - float(cfg["recoger"]["inicio"])) / float(cfg["recoger"]["recoge"])
	_check(worst <= 20.0 and best >= 5.0, "de 5 a 20 s por pez (%.1f a %.1f)" % [best, worst])

	Progress.secrets = {}
	Progress.fish = {}
	Progress.fish_records = {}
	Progress.rods = []
	Progress.hour = 10.0
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	main.go_to("aldea")
	await _real(0.8)
	var v: Village = main.room
	var fz: Fishing = v.fishing
	fz.set_seed(20261203)
	var p: Player = main.player

	_section("dónde se pesca")
	var dock_cell := Vector2i(18, 46)
	_check_eq(fz.spot_at(Vector2(dock_cell) * 32.0 + Vector2(-20, 16), Vector2(dock_cell) * 32.0 + Vector2(16, 16)), "muelle", "desde el muelle, el lago")
	_check_eq(fz.spot_at(Vector2(31, 63) * 32.0 + Vector2(-20, 16), Vector2(33, 63) * 32.0), "orilla", "desde la orilla del lago, peces chicos")
	var stream := _first_water(v, 20)
	_check_eq(fz.spot_at(Vector2(stream) * 32.0 + Vector2(16, 16), Vector2(stream - Vector2i(1, 0)) * 32.0), "arroyo", "el arroyo (truchas)")
	_check_eq(fz.spot_at(v.secrets.pond_center, v.secrets.pond_center + Vector2(60, 0)), "", "el estanque escondido, cerrado hasta las runas")
	Progress.secrets["runas"] = true
	_check_eq(fz.spot_at(v.secrets.pond_center, v.secrets.pond_center + Vector2(60, 0)), "estanque", "y abierto después")

	_section("escena de Simón (la primera tarde, sin caña)")
	Progress.hour = 14.0
	_put(p, Vector2(dock_cell) * 32.0 + Vector2(16, 20))
	p.facing = Vector2.LEFT
	await _frames(4)
	_check(main.dialog.is_open() and main.dialog.text() == tr("FISH_SIMON_1"), "Simón te da su caña de bambú")
	main.dialog.press(0)
	await _frames(2)
	_check(Progress.rods.has("bambu") and fz.tutorial, "la caña es tuya y empieza el tutorial")

	_section("el minijuego (tutorial: pica una mojarra)")
	await _frames(3)
	var spot_it: Interactable = v.find_child("FishSpot", false, false)
	_check(spot_it != null and spot_it.enabled, "frente al agua, el botón dice Pescar")
	_check_eq(spot_it.verb_text(), tr("VERB_FISH"), "Pescar")
	spot_it.used.emit()
	_check(fz.phase == Fishing.Phase.CHARGE and p.state == Player.State.FISH, "mantener carga el lanzamiento")
	fz.step(0.6, true, false)
	_check(fz.charge > 0.4, "la barra se llena (%.2f)" % fz.charge)
	fz.step(0.05, false, false)
	_check_eq(fz.phase, Fishing.Phase.WAIT, "al soltar, el corcho cae y se espera")
	_run_until(fz, Fishing.Phase.BITE, false)
	_check_eq(fz.phase, Fishing.Phase.BITE, "pica: aparece el !")
	fz.step(0.05, true, true)
	_check_eq(fz.phase, Fishing.Phase.REEL, "tocando a tiempo, a recoger")
	var t: float = 0.0
	while fz.phase == Fishing.Phase.REEL and t < 15.0:
		fz.step(0.05, _good_hold(fz), false)
		t += 0.05
	_check_eq(fz.phase, Fishing.Phase.SHOW, "recogiendo y soltando en los tirones, sale el pez (%.1f s)" % t)
	_check(Progress.fish_records.has("mojarra"), "una mojarra al registro")
	fz.step(2.0, false, false)
	await _frames(2)
	_check(main.dialog.is_open() and main.dialog.text() == tr("FISH_SIMON_2"), "Simón: es tu mojarra")
	for i: int in 3:
		main.dialog.press(0)
		await _frames(2)
	_check(not fz.tutorial, "terminó el tutorial")

	_section("la moneda del muelle (una por día)")
	var gold: int = Progress.banked
	_cast(fz, v, 0.1)
	_check(fz.coin, "pescando justo debajo del muelle, la moneda")
	_catch(fz)
	_check_eq(Progress.banked, gold + int(cfg["monedas_muelle"]["oro"]), "da su oro")
	_cast(fz, v, 0.1)
	_check(not fz.coin, "una sola por día")
	_catch(fz)

	_section("de día y de noche")
	var day_ids: Dictionary = {}
	for i: int in 40:
		fz.spot = "muelle"
		fz.charge = 0.8
		fz.call("_pick_fish")
		day_ids[fz.fish_id] = true
	_check(not day_ids.has("tararira"), "de día no pica la tararira")
	Progress.hour = 23.0
	var night_ids: Dictionary = {}
	for i: int in 40:
		fz.spot = "muelle"
		fz.charge = 0.8
		fz.call("_pick_fish")
		night_ids[fz.fish_id] = true
	_check(not night_ids.has("perca"), "de noche no pica la perca")
	await _real(1.2)
	_check(fz.bigotes_visible(), "de noche el Viejo Bigotes se ve bajo el muelle")
	_check(not night_ids.has("viejo_bigotes"), "pero todavía no se pesca")
	Progress.hour = 10.0

	_section("Ramiro y el gato")
	var before: int = Progress.banked
	var fish_n: int = Progress.fish_count()
	main.talk("ramiro")
	await _frames(1)
	var opts: Array[String] = main.dialog.option_texts()
	_check(opts.has(tr("OPT_SELL_FISH")), "Ramiro compra pescados")
	_check(opts.any(func(o: String) -> bool: return o.begins_with(tr("OPT_BUY_ROD").get_slice("(", 0))), "y vende su caña")
	main.dialog.press(opts.find(tr("OPT_SELL_FISH")))
	await _frames(1)
	_check(Progress.fish_count() == 0 and Progress.banked > before and fish_n > 0, "se venden (+%d)" % (Progress.banked - before))
	main.dialog.close()

	_section("la pelea con tensión (R3.2)")
	fz.tutorial = false
	_check_eq(_fight(fz, p, "tararira", "siempre"), "rota", "mantener todo el tiempo, aun en los tirones, corta la línea")
	_check_eq(_fight(fz, p, "tararira", "nunca"), "escapa", "sin recoger, el pez se escapa")
	_check_eq(_fight(fz, p, "tararira", "bien"), "sale", "recoger y soltar en los tirones lo saca")
	var rods: Array = Progress.rods
	Progress.rods = []
	var weak: float = _tension_after(fz, p)
	Progress.rods = ["isla"]
	var strong: float = _tension_after(fz, p)
	Progress.rods = rods
	_check(strong < weak, "una caña mejor aguanta más (%.2f < %.2f)" % [strong, weak])
	p.start_fishing(Vector2.LEFT)
	fz.coin = false
	fz.fish_id = "tararira"
	fz.call("_start_reel")
	var warned: bool = false
	for i: int in 200:
		fz.step(0.05, _good_hold(fz), false)
		warned = warned or fz.pull_warning()
		if fz.pulling:
			break
	_check(warned and fz.pulling, "antes de cada tirón, la línea tiembla (aviso)")
	fz.call("_end", "")
	p.stop_fishing()
	_check(not main.controls._buttons[&"action"].visible or main.controls.interact_text != "", "sin pescar ni nada a tiro, el botón de acción se esconde")
	p.start_fishing(Vector2.LEFT)
	main.controls.sync_action()
	_check(main.controls._buttons[&"action"].visible, "pescando, el botón de acción está (recoge)")
	p.stop_fishing()

	_section("el clima (R3.2)")
	_check_eq(Weather.of_day(12), Weather.of_day(12), "el clima de un día es siempre el mismo")
	var kinds: Dictionary = {}
	for d: int in 60:
		kinds[Weather.of_day(d)] = true
	_check(kinds.size() == 3, "en 60 días hay despejado, nublado y lluvia %s" % [kinds.keys()])
	_check(v.find_children("*", "Weather", true, false).size() == 1, "la región tiene su clima")
	_check_eq(_share(fz, "lluvia", "trucha_arcoiris"), true, "con lluvia la trucha arcoíris pica más que despejado")
	Weather.forced = ""

	_section("registro de pesca")
	main.inventory.open()
	main.inventory.show_tab("pesca")
	await _frames(2)
	var log: Node = main.inventory.find_child("FishLog", true, false)
	_check(log != null and log.find_children("Fish_*", "", true, false).size() == 12, "los 12 peces")
	var unknown: Node = log.find_child("Fish_lucio", true, false) if log else null
	_check(unknown != null and unknown.find_child("Unknown", true, false) != null and unknown.find_children("*", "TextureRect", true, false).is_empty(), "los que faltan, un \"?\" sin silueta (R3.8a)")
	main.inventory.close()
	main.queue_free()
	await _frames(2)
	_finish()


func _cast(fz: Fishing, v: Village, charge: float) -> void:
	var p: Player = fz.player()
	_put(p, Vector2(18, 46) * 32.0 + Vector2(16, 20))
	p.facing = Vector2.LEFT
	fz.spot = "muelle"
	fz.call("_begin")
	fz.charge = charge
	fz.step(0.0, false, false)


func _catch(fz: Fishing) -> void:
	_run_until(fz, Fishing.Phase.BITE, false)
	fz.step(0.05, true, true)
	var t: float = 0.0
	while fz.phase == Fishing.Phase.REEL and t < 15.0:
		fz.step(0.05, _good_hold(fz), false)
		t += 0.05
	fz.step(2.0, false, false)


## Una pelea con un pez dado: "siempre" mantiene, "nunca" suelta, "bien" juega bien. Devuelve rota, escapa o sale.
func _fight(fz: Fishing, p: Player, id: String, how: String) -> String:
	p.start_fishing(Vector2.LEFT)
	fz.coin = false
	fz.fish_id = id
	fz.call("_start_reel")
	var t: float = 0.0
	while fz.phase == Fishing.Phase.REEL and t < 20.0:
		var held: bool = how == "siempre" or (how == "bien" and _good_hold(fz))
		fz.step(0.05, held, false)
		t += 0.05
	var out: String = "sale" if fz.phase == Fishing.Phase.SHOW else ("rota" if fz.tension >= 1.0 else "escapa")
	if fz.phase == Fishing.Phase.SHOW:
		fz.step(3.0, false, false)
	fz.call("_end", "")
	p.stop_fishing()
	return out


## La tensión después de 1 s manteniendo, sin tirones.
func _tension_after(fz: Fishing, p: Player) -> float:
	p.start_fishing(Vector2.LEFT)
	fz.coin = true
	fz.call("_start_reel")
	fz.step(1.0, true, false)
	var out: float = fz.tension
	fz.call("_end", "")
	p.stop_fishing()
	return out


## Qué parte de las picadas del arroyo de día es de ese pez, con ese clima, comparado con despejado.
func _share(fz: Fishing, weather: String, id: String) -> bool:
	var count: Callable = func(w: String) -> int:
		Weather.forced = w
		fz.set_seed(77)
		fz.spot = "arroyo"
		fz.charge = 0.5
		var n: int = 0
		for i: int in 400:
			fz.call("_pick_fish")
			n += 1 if fz.fish_id == id else 0
		return n
	return count.call(weather) > count.call("despejado")


## R3.2: un jugador que juega bien: recoge, y suelta cuando la línea tiembla, cuando tira o si se tensa mucho.
func _good_hold(fz: Fishing) -> bool:
	return fz.tension < 0.6 and not fz.pulling and not fz.pull_warning()


func _run_until(fz: Fishing, ph: Fishing.Phase, held: bool) -> void:
	var t: float = 0.0
	while fz.phase != ph and fz.phase != Fishing.Phase.IDLE and t < 10.0:
		fz.step(0.05, held, false)
		t += 0.05


func _first_water(v: Village, row: int) -> Vector2i:
	for x: int in range(90, 120):
		if v._char(Vector2i(x, row)) == "~":
			return Vector2i(x, row)
	return Vector2i(-1, -1)


func _put(p: Player, at: Vector2) -> void:
	p.global_position = at
	p.reset_physics_interpolation()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
