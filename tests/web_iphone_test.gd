extends "res://tests/test_base.gd"
## Hito iPhone (v0.20.0): lo que baja la memoria sin que se note y la página propia del export web.
## - la carga muestra el porcentaje y su barra se ve (va arriba de la ilustración);
## - la carga y el título no dejan sus ilustraciones en memoria al irse;
## - el título pide por adelantado solo la voz y los primeros planos, y solo si no hay partida para seguir;
##   Continuar (drop_prefetch) suelta lo pedido; el prólogo pide los planos de a poco;
## - la música se carga recién al sonar; las normales se sueltan al cambiar de lugar;
## - el preset web: sin hilos, la página propia, el lienzo lo dimensiona la página (área segura) y web/ fuera del pck.


func _initialize() -> void:
	_section("Pantalla de carga")
	var loading := LoadingScreen.new()
	root.add_child(loading)
	await process_frame
	var pct: Label = loading.find_child("Percent", true, false)
	_check(pct != null, "tiene el porcentaje")
	_check(LoadingScreen.percent_text(0.42).contains("42"), "42 %% (%s)" % LoadingScreen.percent_text(0.42))
	_check(LoadingScreen.percent_text(1.5).contains("100"), "no pasa de 100")
	var bar: Control = loading.find_child("Bar", true, false)
	var bg: Control = loading.find_child("Background", true, false)
	_check(bar != null and bg != null and bar.get_index() > bg.get_index(), "la barra va arriba de la ilustración")
	_check(ResourceLoader.has_cached(LoadingScreen.BG_PATH), "la ilustración se carga al armar la pantalla")
	loading.queue_free()
	await _frames(3)
	_check(not ResourceLoader.has_cached(LoadingScreen.BG_PATH), "y se libera con la pantalla")

	_section("Título")
	Prologue.drop_prefetch()
	var title := TitleScreen.new()
	title.setup(Progress.START_HOUR, true)
	root.add_child(title)
	await _frames(2)
	_check(Prologue.requested().is_empty(), "con partida para seguir no pide el prólogo por adelantado")
	var shown: String = TitleScreen.NIGHT_PATH if title.night else TitleScreen.DAY_PATH
	var other: String = TitleScreen.DAY_PATH if title.night else TitleScreen.NIGHT_PATH
	_check(ResourceLoader.has_cached(shown), "carga la ilustración que se ve")
	_check(not ResourceLoader.has_cached(other), "y no la otra")
	title.queue_free()
	await _frames(3)
	_check(not ResourceLoader.has_cached(shown), "la ilustración se libera con el título")

	var fresh := TitleScreen.new()
	fresh.setup(Progress.START_HOUR, false)
	root.add_child(fresh)
	await _frames(2)
	var data: Dictionary = Prologue.load_json(Prologue.DATA_PATH)
	var planes: Array = data["planos"]
	var asked: Array[String] = Prologue.requested()
	var voice: String = str(Prologue.times_for(Prologue.voice_language())["audio"])
	_check(asked.has(voice) or Prologue.has_voice(voice), "sin partida pide la voz")
	_check(_has_plane(asked, planes[0]), "y el primer plano")
	_check(not _has_plane(asked, planes[planes.size() - 1]), "pero no el último (de a poco)")
	fresh.queue_free()
	Prologue.drop_prefetch()
	await _frames(3)
	_check(Prologue.requested().is_empty(), "Continuar suelta lo pedido")
	_check(not ResourceLoader.has_cached(str(planes[planes.size() - 1]["capas"][0]["imagen"])), "ninguna imagen del prólogo queda cargada")

	_section("Prólogo de a poco")
	var pr := Prologue.new()
	root.add_child(pr)
	await _frames(2)
	var later: int = mini(Prologue.AHEAD + 1, planes.size() - 1)
	_check(not _has_plane(Prologue.requested(), planes[later]) and not ResourceLoader.has_cached(str(planes[later]["capas"][0]["imagen"])), "al empezar no carga el plano %d" % (later + 1))
	pr.seek(pr.frame_start(later) - 2.5)
	await _frames(2)
	_check(_has_plane(Prologue.requested(), planes[later]) or ResourceLoader.has_cached(str(planes[later]["capas"][0]["imagen"])), "lo pide antes de que haga falta")
	pr.queue_free()
	await _frames(3)
	_check(Prologue.requested().is_empty(), "al irse no deja nada pedido")
	_check(not ResourceLoader.has_cached(str(planes[0]["capas"][0]["imagen"])), "ni imágenes cargadas")

	_section("Música al sonar")
	var audio: Node = root.get_node_or_null("Audio")
	_check(audio != null, "hay Audio")
	if audio:
		var ids: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))["music"].keys()
		var unplayed: String = ""
		for id: String in ids:
			if not audio.call("is_music_loaded", id):
				unplayed = id
				break
		_check(unplayed != "", "hay temas sin cargar mientras no suenan")
		if unplayed != "":
			_check(audio.call("play_music", unplayed, 0.0), "%s suena" % unplayed)
			_check(audio.call("is_music_loaded", unplayed), "y recién ahí se carga")
			audio.call("stop_music", 0.0)

	_section("Normales")
	Lighting.release()
	var tex: Texture2D = _with_normal_map("res://assets/normales")
	_check(tex != null, "hay una textura con normales")
	if tex:
		_check(Lighting.with_normals(tex) is CanvasTexture, "con su mapa de normales")
		_check(Lighting.cached() > 0, "queda en la caché mientras se usa")
		Lighting.release()
		_check_eq(Lighting.cached(), 0, "al cambiar de lugar la caché se suelta")

	_section("WebShell")
	WebShell.step("prueba")
	_check_eq(WebShell.last_step, "prueba", "anota el paso")
	_check(WebShell.memory().has("texturas"), "y la memoria")

	_section("Export web")
	var preset: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(preset.contains("variant/thread_support=false"), "sin hilos (no hace falta SharedArrayBuffer)")
	_check(preset.contains("html/custom_html_shell=\"res://web/shell.html\""), "con la página propia")
	_check(preset.contains("html/canvas_resize_policy=0"), "el lienzo lo dimensiona la página (área segura)")
	_check(preset.contains("web/*"), "web/ fuera del pck")
	var shell: String = FileAccess.get_file_as_string("res://web/shell.html")
	for must: String in ["$GODOT_CONFIG", "$GODOT_URL", "$GODOT_HEAD_INCLUDE", "__BIGGAME_VERSION__", "<!--BG_PAGINAS-->", "viewport-fit=cover", "apple-mobile-web-app-capable", "safe-area-inset-left", "bgPaso", "orientation: portrait", "AUDIO_RATE = IOS ? 24000"]:
		_check(shell.contains(must), "la página tiene %s" % must)
	_finish()


func _has_plane(paths: Array, plane: Dictionary) -> bool:
	for layer: Dictionary in plane["capas"]:
		if paths.has(str(layer["imagen"])):
			return true
	return false


## Una textura del juego que tiene mapa de normales (assets/normales/<ruta>_n.png).
func _with_normal_map(dir: String) -> Texture2D:
	for f: String in ResourceLoader.list_directory(dir):
		var path: String = dir.path_join(f)
		if f.ends_with("/"):
			var t: Texture2D = _with_normal_map(path.trim_suffix("/"))
			if t:
				return t
		elif f.ends_with("_n.png"):
			var src: String = "res://assets/" + path.trim_prefix("res://assets/normales/").trim_suffix("_n.png") + ".png"
			if ResourceLoader.exists(src):
				return load(src)
	return null


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame
