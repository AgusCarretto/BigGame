extends "res://tests/touch_base.gd"
## R3.10a: el nombre del juego ("Los Diez Sellos" / "The Ten Seals") sale de un solo lugar (i18n/textos.csv) y se ve en
## todo lo del jugador; "BigGame" queda solo como nombre interno (carpeta del guardado: las opciones no se pierden).
## El título: el logo del idioma (sin el nombre en letra suelta) y los botones de cuero y oro viejo, con el dedo.


func _initialize() -> void:
	_section("un solo lugar")
	TranslationServer.set_locale("es")
	_check_eq(TranslationServer.translate("GAME_NAME"), "Los Diez Sellos", "nombre en español")
	_check_eq(TranslationServer.translate("GAME_SHORT"), "Diez Sellos", "nombre corto en español")
	_check_eq(GameTitle.full_name(), "Los Diez Sellos", "GameTitle lo lee del CSV")
	_check_eq(GameTitle.logo_path(), "res://assets/propio/logo_es.png", "logo en español")
	TranslationServer.set_locale("en")
	_check_eq(TranslationServer.translate("GAME_NAME"), "The Ten Seals", "nombre en inglés")
	_check_eq(TranslationServer.translate("GAME_SHORT"), "Ten Seals", "nombre corto en inglés")
	_check_eq(GameTitle.logo_path(), "res://assets/propio/logo_en.png", "logo en inglés")
	# Ningún otro lugar escribe el nombre: el juego, la página y los scripts lo leen del CSV.
	for path: String in _files("res://game", ".gd") + ["res://web/shell.html", "res://tools/export_web.ps1", "res://tools/publish_pages.ps1", "res://tools/arte/logo.js"]:
		var text: String = FileAccess.get_file_as_string(path)
		for literal: String in ["Los Diez Sellos", "The Ten Seals", "Diez Sellos", "Ten Seals"]:
			_check(not text.contains(literal), "%s no escribe \"%s\"" % [path.get_file(), literal])
	for path: String in _files("res://game", ".gd"):
		_check(not FileAccess.get_file_as_string(path).contains("\"BigGame\""), "%s no muestra BigGame" % path.get_file())

	_section("guardado en el mismo lugar")
	# config/name decide user:// y la clave del localStorage (core/save.gd): si cambiara, se perderían las opciones.
	_check_eq(str(ProjectSettings.get_setting("application/config/name")), "BigGame", "nombre interno sin cambiar")
	_check(not bool(ProjectSettings.get_setting("application/config/use_custom_user_dir", false)), "sin carpeta propia")
	_check(OS.get_user_data_dir().ends_with("app_userdata/BigGame"), "user:// sigue en app_userdata/BigGame (%s)" % OS.get_user_data_dir())

	_section("página web")
	var shell: String = FileAccess.get_file_as_string("res://web/shell.html")
	for must: String in ["__NOMBRE_ES__", "__NOMBRE_EN__", "__CORTO_ES__", "__CORTO_EN__", "<title>__NOMBRE_ES__</title>", "logo_es.png", "logo_en.png", "bg-manifest", "MutationObserver"]:
		_check(shell.contains(must), "la página tiene %s" % must)
	_check(not shell.contains("BigGame"), "la página no dice BigGame")
	_check(not shell.contains("<title>$GODOT_PROJECT_NAME</title>"), "la pestaña no usa el nombre interno")
	var export_ps: String = FileAccess.get_file_as_string("res://tools/export_web.ps1")
	_check(export_ps.contains("nombre_juego.ps1") and export_ps.contains("logo_es.png"), "el export pone el nombre y copia el logo")
	var pages: String = FileAccess.get_file_as_string("res://tools/publish_pages.ps1")
	_check(pages.contains("the-ten-seals") and pages.contains("manifest-$lang.webmanifest"), "Pages: repo the-ten-seals y un manifest por idioma")
	for f: String in ["res://web/logo_es.png", "res://web/logo_en.png", "res://web/icono-180.png", "res://web/icono-192.png", "res://web/icono-512.png"]:
		_check(FileAccess.file_exists(f), "%s existe" % f)

	_section("ícono")
	var icon := Image.load_from_file(ProjectSettings.globalize_path("res://assets/propio/icono.png"))
	_check(icon != null and icon.get_size() == Vector2i(512, 512), "ícono de 512")
	_check_eq(str(ProjectSettings.get_setting("application/config/icon")), "res://assets/propio/icono.png", "es el del proyecto")

	_section("logo")
	for l: String in ["es", "en"]:
		var tex: Texture2D = load(GameTitle.logo_path(l))
		_check(tex != null and tex.get_width() <= 320 and tex.get_height() <= 150, "logo %s entra arriba del título (%s)" % [l, tex.get_size() if tex else "-"])
		_check(_seals(tex.get_image()) == 10, "logo %s: diez sellos en la fila, ni uno más (%d)" % [l, _seals(tex.get_image())])

	_section("título con el dedo")
	TranslationServer.set_locale("es")
	var t := TitleScreen.new()
	t.setup(9.0, true)
	root.add_child(t)
	await _frames(3)
	var logo := t.find_child("Logo", true, false) as TextureRect
	_check(logo != null and logo.texture.resource_path == GameTitle.logo_path("es"), "el logo en español")
	for l: Node in t.find_children("*", "Label", true, false):
		_check(not (l as Label).text.contains("Sellos"), "el nombre no va en letra suelta")
	var cont: Button = t.button(&"continue")
	var sb := cont.get_theme_stylebox("normal") as StyleBoxTexture
	_check(sb != null and sb.texture == TitleScreen.BUTTONS, "botones de cuero y oro viejo")
	_check(sb != null and sb.region_rect.position.x == 48, "con partida, Continuar es el principal")
	_check((t.button(&"new").get_theme_stylebox("normal") as StyleBoxTexture).region_rect.position.x == 0, "Nueva partida, normal")
	var logo_rect := Rect2(logo.global_position, logo.size)
	for id: StringName in [&"continue", &"new", &"options"]:
		var b: Button = t.button(id)
		_check(not logo_rect.intersects(Rect2(b.global_position, b.size)), "%s no tapa el logo" % id)
	var got: Array = []
	t.continue_game.connect(func() -> void: got.append(true))
	await _tap(cont, "Continuar")
	_check(got.size() == 1, "Continuar responde al dedo")
	await _tap(t.button(&"new"), "Nueva partida")
	_check(t.is_confirming(), "Nueva partida con partida guardada pide confirmar")
	t.queue_free()
	await _frames(2)
	TranslationServer.set_locale("en")
	var fresh := TitleScreen.new()
	fresh.setup(9.0, false)
	root.add_child(fresh)
	await _frames(3)
	_check((fresh.find_child("Logo", true, false) as TextureRect).texture.resource_path == GameTitle.logo_path("en"), "el logo en inglés")
	_check((fresh.button(&"new").get_theme_stylebox("normal") as StyleBoxTexture).region_rect.position.x == 48, "sin partida, Nueva partida es el principal")
	var started: Array = []
	fresh.new_game.connect(func() -> void: started.append(true))
	await _tap(fresh.button(&"new"), "New game")
	_check(started.size() == 1, "New game responde al dedo")
	fresh.queue_free()
	TranslationServer.set_locale("es")
	_finish()


## Cuenta los sellos del logo: manchas opacas de más de 120 px conectadas, separadas por el contorno oscuro (las letras
## y el dintel no cuentan: son más altas, más anchas o más grandes que un sello).
func _seals(img: Image) -> int:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var count: int = 0
	for y: int in h:
		for x: int in w:
			if seen[y * w + x] == 1 or not _stone(img.get_pixel(x, y)):
				continue
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			var n: int = 0
			var gold: int = 0
			var r := Rect2i(x, y, 1, 1)
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				n += 1
				var pc: Color = img.get_pixel(p.x, p.y)
				if pc.s > 0.4 and pc.v > 0.4:
					gold += 1
				r = r.expand(p)
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] == 1 or not _stone(img.get_pixel(q.x, q.y)):
						continue
					seen[q.y * w + q.x] = 1
					stack.append(q)
			# Un sello: casi redondo, de 15 a 28 px de lado (R3.11a: los de la fila miden 17 sin el contorno), con su
			# marca de oro adentro (la piedra de las letras no llega a ese oro).
			if n > 120 and gold >= 8 and absi(r.size.x - r.size.y) <= 3 and r.size.x >= 15 and r.size.x <= 28:
				count += 1
	return count


## Parte de un sello o de una letra: opaca y no del contorno oscuro (R3.11a: la piedra es cálida; el oro de la marca y
## el canto de las letras también cuentan).
func _stone(c: Color) -> bool:
	return c.a > 0.9 and c.v > 0.15


func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out
