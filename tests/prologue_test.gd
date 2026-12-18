extends "res://tests/touch_base.gd"
## @tiempo 150
## El prólogo (R3.10b): cinco planos de 7 a 8,5 s, 40 s como máximo con el logo; guion en el CSV (frase por frase:
## voz y subtítulo); subtítulos siempre, en los dos idiomas, sincronizados con la voz; movimiento constante y
## partículas; un toque pasa al plano siguiente; "Saltar" desde el primer segundo; puntitos; "Tocá para seguir" la
## primera vez; sin sonido y con el audio bloqueado avanza igual; al final, el logo. Con toques de verdad.

const MAX_TOTAL: float = 40.0


func _initialize() -> void:
	var data: Dictionary = Prologue.load_json(Prologue.DATA_PATH)
	var planes: Array = data["planos"]
	var csv: Dictionary = _csv_keys()

	_section("datos")
	_check_eq(planes.size(), 5, "las 5 imágenes")
	for lang: String in ["es", "en"]:
		var t: Dictionary = Prologue.times_for(lang)
		_check(ResourceLoader.exists(str(t["audio"])), "%s: la voz existe" % lang)
		var stream: AudioStream = load(str(t["audio"]))
		_check(absf(stream.get_length() - float(t["duracion"])) < 0.1, "%s: la voz dura lo que dice la tabla (%.2f)" % [lang, stream.get_length()])
		var total: float = float(t["duracion"]) + float(data["logo"])
		_check(total <= MAX_TOTAL, "%s: %.1f s con el logo (máximo %d)" % [lang, total, MAX_TOTAL])
		var tp: Array = t["planos"]
		_check_eq(tp.size(), planes.size(), "%s: un tramo por plano" % lang)
		var prev: float = 0.0
		for i: int in tp.size():
			var a: float = float(tp[i]["desde"])
			var b: float = float(tp[i]["hasta"])
			_check(is_equal_approx(a, prev), "%s: plano %d sin hueco" % [lang, i + 1])
			_check(b - a >= 7.0 - 0.001 and b - a <= 8.5 + 0.001, "%s: plano %d de %.2f s (7 a 8,5)" % [lang, i + 1, b - a])
			prev = b
		_check(is_equal_approx(prev, float(t["duracion"])), "%s: el último plano termina con la voz" % lang)
		var per_plane: Dictionary = {}
		for c: Dictionary in t["frases"]:
			var p: int = int(c["plano"])
			per_plane[p] = int(per_plane.get(p, 0)) + 1
			_check(csv.has(str(c["clave"])), "%s: %s está en el CSV" % [lang, c["clave"]])
			_check(float(c["desde"]) >= float(tp[p]["desde"]) + 0.3 and float(c["hasta"]) <= float(tp[p]["hasta"]) - 0.5, "%s: %s se dice dentro de su plano" % [lang, c["clave"]])
		for i: int in planes.size():
			_check(per_plane.get(i, 0) >= 1 and per_plane.get(i, 0) <= 3, "%s: plano %d con 1 a 3 frases" % [lang, i + 1])
	for i: int in planes.size():
		_check(not (planes[i].get("particulas", []) as Array).is_empty(), "plano %d con partículas" % (i + 1))
		var z: Array = planes[i]["zoom"]
		_check(absf(float(z[1]) - float(z[0])) >= 0.08, "plano %d se mueve (zoom)" % (i + 1))
	# El guion dice "los Diez", sin dudar del número; nada de un undécimo.
	var eleven := RegEx.create_from_string("\\b(once|undécim\\w*|eleven|eleventh)\\b")
	for key: String in csv:
		if key.begins_with("PROLOGUE_"):
			var es: String = str(csv[key][1]).to_lower()
			var en: String = str(csv[key][0]).to_lower()
			_check(eleven.search(es) == null and eleven.search(en) == null, "%s no habla de un undécimo" % key)
			for bad: String in ["diez viajeros", "ten travelers", "simón", "simon", "alma"]:
				_check(not es.contains(bad) and not en.contains(bad), "%s no dice \"%s\"" % [key, bad])
	_check(eleven.search("entonces bajaron") == null and eleven.search("eran once") != null, "la búsqueda del undécimo es por palabra")
	_check(str(csv["PROLOGUE_1_1"][1]).contains("los Diez"), "dice los Diez")

	var settings: Node = root.get_node_or_null("Settings")
	if settings:
		settings.set("language", "es")
		settings.call("forget_seen", Prologue.TIP_ID)

	_section("arranque, subtítulos y Saltar")
	var pr := Prologue.new()
	root.add_child(pr)
	await _frames(1)
	_check(pr.spinner_visible(), "el primer cuadro: se ve que carga")
	_check(pr.skip_visible(), "Saltar a la vista desde el principio")
	_check(_dots(pr) != null and _dots(pr).visible, "los puntitos se ven")
	await _real(0.9)
	_check(not pr.spinner_visible(), "cargado, el indicador se va")
	_check_eq(pr.index, 0, "primer plano")
	var first: Dictionary = pr.cues()[0]
	await _until(func() -> bool: return pr.time() >= float(first["desde"]) + 0.2, 3.0)
	_check_eq(pr.subtitle(), TranslationServer.translate(str(first["clave"])), "el subtítulo de la primera frase, en español")
	_check(pr.subtitle_box().get_global_rect().end.y >= 359.0, "la franja del subtítulo va abajo")
	_check(pr.voice().bus == &"SFX", "la voz va en el bus de efectos")
	await _until(func() -> bool: return pr.tip_visible(), 3.0)
	_check(pr.tip_visible(), "la primera vez, \"Tocá para seguir\"")

	_section("un toque pasa al plano siguiente")
	await _hold_at(Vector2(320, 150), 0.05)
	await _frames(2)
	_check_eq(pr.index, 1, "el toque lleva al plano 2")
	_check(absf(pr.time() - pr.frame_start(1)) < 0.6, "el reloj salta al plano 2 (%.2f)" % pr.time())
	if pr.voice().playing and pr.voice().get_playback_position() > 0.0:
		_check(absf(pr.voice().get_playback_position() - pr.time()) < 0.4, "la voz salta con el plano")
	_check(not pr.tip_visible(), "el aviso se va con el primer toque")
	if settings:
		_check(bool(settings.call("has_seen", Prologue.TIP_ID)), "y queda guardado")
	var c2: Dictionary = _first_cue_of(pr, 1)
	await _until(func() -> bool: return pr.time() >= float(c2["desde"]) + 0.1, 3.0)
	_check_eq(pr.subtitle(), TranslationServer.translate(str(c2["clave"])), "el subtítulo cambia con el plano")
	var before: float = pr.time()
	await _tap(pr._skip, "Saltar")
	_check(pr.time() >= pr.length(), "Saltar va al final (%.2f → %.2f)" % [before, pr.time()])
	await _until(func() -> bool: return pr.logo_visible(), 2.0)
	_check(pr.logo_visible(), "Saltar muestra el logo")
	var ended: Array = [false]
	var loading_at_end: Array = [false]
	pr.finished.connect(func() -> void:
		ended[0] = true
		var l: Label = pr.find_child("Loading", true, false) as Label
		loading_at_end[0] = l != null and l.is_visible_in_tree() and pr.logo_visible())
	await _until(func() -> bool: return ended[0], 3.0)
	_check(ended[0], "y termina enseguida")
	_check(loading_at_end[0], "al terminar, el logo con \"Cargando…\" (se arma la casa)")
	pr.queue_free()
	await _frames(2)

	_section("en inglés, sin sonido, hasta el logo")
	if settings:
		settings.set("language", "en")
		settings.set("muted", true)
	var en := Prologue.new()
	root.add_child(en)
	await _frames(2)
	_check_eq(en.lang, "en", "voz en inglés")
	_check(not en.tip_visible(), "el aviso ya se vio: no vuelve")
	en.seek(en.frame_start(4) + 0.2)
	var last: Dictionary = _first_cue_of(en, 4)
	await _until(func() -> bool: return en.time() >= float(last["desde"]) + 0.1, 3.0)
	_check_eq(en.subtitle(), TranslationServer.translate(str(last["clave"])), "subtítulo en inglés")
	var t0: float = en.time()
	await _real(1.0)
	_check(en.time() - t0 > 0.8, "sin sonido el reloj avanza igual (%.2f s)" % (en.time() - t0))
	await _hold_at(Vector2(320, 150), 0.05)
	await _frames(2)
	_check(en.time() >= en.length(), "un toque en el último plano va al logo")
	await _until(func() -> bool: return en.logo_visible(), 2.0)
	_check(en.logo_visible(), "el logo al final")
	_check(not en.skip_visible(), "con el logo, sin Saltar")
	var en_end: Array = [false]
	en.finished.connect(func() -> void: en_end[0] = true)
	await _hold_at(Vector2(320, 150), 0.05)
	await _frames(3)
	_check(en_end[0], "un toque en el logo termina")
	en.queue_free()
	await _frames(2)
	if settings:
		settings.set("muted", false)
		settings.set("language", "es")

	_section("audio bloqueado (iOS): avanza por tiempo")
	Prologue.audio_blocked = true
	var blk := Prologue.new()
	root.add_child(blk)
	await _frames(2)
	_check(not blk.voice().playing, "la voz no suena")
	blk.seek(blk.frame_end(0) - 0.6)
	await _real(1.0)
	_check_eq(blk.index, 1, "pasa solo al plano 2 sin voz")
	var c_blk: Dictionary = _first_cue_of(blk, 1)
	await _until(func() -> bool: return blk.time() >= float(c_blk["desde"]) + 0.1, 3.0)
	_check_eq(blk.subtitle(), TranslationServer.translate(str(c_blk["clave"])), "con subtítulo aunque no haya voz")
	# El audio se destraba tarde: la voz arranca donde va el reloj, no desde el principio.
	Prologue.audio_blocked = false
	await _real(1.5)
	_check(blk.voice().playing, "cuando se puede, la voz suena")
	if blk.voice().get_playback_position() > 0.0:
		_check(absf(blk.voice().get_playback_position() - blk.time()) < 0.5, "y va con el reloj (%.2f / %.2f)" % [blk.voice().get_playback_position(), blk.time()])
	blk.queue_free()
	await _frames(2)

	_section("movimiento: nunca quieto")
	var snap: bool = root.snap_2d_transforms_to_pixel
	_check(snap, "el juego pega los dibujos al píxel")
	var mv := Prologue.new()
	root.add_child(mv)
	await _frames(2)
	_check(not root.snap_2d_transforms_to_pixel, "durante el prólogo la imagen se mueve suave (sin pegarse al píxel: no tiembla)")
	for i: int in mv.frame_count():
		mv.seek(mv.frame_start(i) + 1.0)
		await _frames(2)
		var plane: Control = mv._planes.get(i)
		_check(plane != null and plane.find_children("*", "CPUParticles2D", true, false).size() >= 1, "plano %d con partículas" % (i + 1))
		var img: TextureRect = plane.get_child(0) as TextureRect
		var s0: float = img.scale.x
		var p0: Vector2 = img.position
		await _real(1.0)
		_check(absf(img.scale.x - s0) > 0.005 or img.position.distance_to(p0) > 1.0, "plano %d se mueve en 1 s" % (i + 1))
	mv.queue_free()
	await _frames(2)
	_check_eq(root.snap_2d_transforms_to_pixel, snap, "al irse, el juego vuelve a pegar los dibujos al píxel")
	_finish()


## Espera (en tiempo real) hasta que `ok` dé true o pasen `seconds`.
func _until(ok: Callable, seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not ok.call() and Time.get_ticks_msec() < end:
		await process_frame


func _first_cue_of(pr: Prologue, plane: int) -> Dictionary:
	for c: Dictionary in pr.cues():
		if int(c["plano"]) == plane:
			return c
	return {}


func _dots(pr: Prologue) -> Control:
	return pr.find_child("Dots", true, false) as Control


## clave -> [en, es]
func _csv_keys() -> Dictionary:
	var out: Dictionary = {}
	var f := FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() >= 3:
			out[row[0]] = [row[1], row[2]]
	return out
