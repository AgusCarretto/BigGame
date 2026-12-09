extends "res://tests/test_base.gd"
## R2.6, voz del prólogo: cada idioma usa su audio y su tabla de tiempos (data/prologo_tiempos.json), los planos
## cubren la voz entera sin huecos, los cortes caen en pausas, la última imagen termina junto con la voz y el
## prólogo termina cuando termina ella. "Saltar" desde el inicio y la voz en el bus de los efectos (volumen de Opciones).


func _initialize() -> void:
	var settings: Node = root.get_node_or_null("Settings")
	var before: String = str(settings.get("language")) if settings else ""
	var data: Dictionary = Prologue.load_json(Prologue.DATA_PATH)
	var planes: int = (data["planos"] as Array).size()
	var heard: Dictionary = {}

	for lang: String in ["es", "en"]:
		_section("Idioma: %s" % lang)
		if settings:
			settings.set("language", lang)
		_check_eq(Prologue.voice_language(), lang, "la voz sigue al idioma de Opciones")
		var t: Dictionary = Prologue.times_for(lang)
		_check(str(t["audio"]).contains("prologo_%s." % lang), "audio propio (%s)" % t["audio"])
		_check(ResourceLoader.exists(str(t["audio"])), "el audio existe")
		var stream: AudioStream = load(str(t["audio"]))
		_check(stream != null and absf(stream.get_length() - float(t["duracion"])) < 0.05, "la tabla dice lo que dura el audio (%.2f s)" % (stream.get_length() if stream else 0.0))
		heard[lang] = t["audio"]
		var ps: Array = t["planos"]
		_check_eq(ps.size(), planes, "un tramo por plano")
		_check_eq(float(ps[0]["desde"]), 0.0, "el primero arranca con la voz")
		_check(absf(float(ps[-1]["hasta"]) - float(t["duracion"])) < 0.001, "la última imagen termina junto con la voz")
		var frases: Array = t["frases"]
		var ok_cuts: bool = true
		var ok_cover: bool = true
		for i: int in ps.size():
			var f: Array = ps[i]["frases"]
			if i > 0:
				ok_cover = ok_cover and absf(float(ps[i]["desde"]) - float(ps[i - 1]["hasta"])) < 0.001 and int(f[0]) == int(ps[i - 1]["frases"][1]) + 1
				# El corte cae entre el final de una frase y el principio de la siguiente (en la pausa).
				var cut: float = float(ps[i]["desde"])
				ok_cuts = ok_cuts and cut > float(frases[int(f[0]) - 1][1]) and cut < float(frases[int(f[0])][0])
			var dur: float = float(ps[i]["hasta"]) - float(ps[i]["desde"])
			_check(dur > 10.0 and dur < 30.0, "plano %d: %.1f s" % [i + 1, dur])
		_check(ok_cover, "los planos cubren todas las frases, sin huecos")
		_check(ok_cuts, "cada corte cae en una pausa")
		_check_eq(int(ps[-1]["frases"][1]), frases.size() - 1, "la última frase va en el último plano")

		var pr := Prologue.new()
		root.add_child(pr)
		await process_frame
		_check_eq(pr.audio_path(), str(t["audio"]), "el prólogo usa ese audio")
		var voice: AudioStreamPlayer = pr.get_node("Voice")
		_check_eq(voice.bus, &"SFX", "la voz respeta el volumen de efectos de Opciones")
		_check(pr.skip_visible(), "Saltar a la vista desde el inicio")
		_check_eq(pr.index, 0, "arranca en el primer plano")
		# Cerca del final del último plano: se ve el último, y el fundido final ya empezó.
		var ended: Array = [false]
		pr.finished.connect(func() -> void: ended[0] = true)
		pr.seek(pr.length() - 0.5)
		await process_frame
		_check_eq(pr.index, planes - 1, "al final se ve el último plano")
		var limit: int = Time.get_ticks_msec() + 3000
		while not ended[0] and Time.get_ticks_msec() < limit:
			await process_frame
		_check(ended[0], "el prólogo termina cuando termina la voz")
		pr.queue_free()
		await process_frame

	_check(heard["es"] != heard["en"], "cada idioma tiene su audio")
	if settings:
		settings.set("language", before)
	_finish()
