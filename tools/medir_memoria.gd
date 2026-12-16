extends SceneTree
## Mide la memoria en cuatro momentos: arranque, título, aldea y mazmorra (piso 1). Para comparar antes y después de
## bajar memoria (hito iPhone). Escribe una tabla y, con un segundo argumento, la guarda en JSON.
## No toca la partida guardada.
## Uso: godot --path . --windowed --resolution 1280x720 --script res://tools/medir_memoria.gd [-- salida.json]
##
## - textura: lo que ocupan las texturas en la GPU (sin VRAM comprimida, cada píxel son 4 bytes);
## - estática: memoria del motor en la CPU (recursos cargados, nodos, scripts; incluye los sonidos);
## - audio: los sonidos cargados en memoria (AudioStreamWAV) y cuánto ocupan ya decodificados (en la web, el modo
##   sample los pasa enteros a float de 32 bits en el navegador).

var rows: Array = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Main.ask_for_hero = false
	await _wait(0.3)
	_measure("arranque")
	var boot: Node = load("res://game/start/boot.tscn").instantiate()
	root.add_child(boot)
	var limit: int = Time.get_ticks_msec() + 30000
	while boot.get("title") == null and Time.get_ticks_msec() < limit:
		await process_frame
	await _wait(1.0)
	_measure("titulo")
	# Como Continuar: lo que el título pidió para el prólogo se suelta (desde el hito iPhone).
	Prologue.drop_prefetch()
	boot.queue_free()
	await _wait(0.3)
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.5)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chico", "nombre": "Agus"}
	main.go_to("aldea")
	await _wait(2.0)
	_measure("aldea")
	main.call("_new_incursion", 1)
	await _wait(2.0)
	_measure("mazmorra")
	main.call("_new_incursion", 5)
	await _wait(2.0)
	_measure("piso5")
	print("")
	print("%-10s %9s %9s %9s %8s %8s %9s" % ["momento", "textura", "estatica", "video", "objetos", "nodos", "audio*"])
	for r: Dictionary in rows:
		print("%-10s %8.1fM %8.1fM %8.1fM %8d %8d %8.1fM" % [r["momento"], r["textura_mb"], r["estatica_mb"], r["video_mb"], r["objetos"], r["nodos"], r["audio_pcm_mb"]])
	print("* audio: sonidos cargados, decodificados a float de 32 bits (lo que ocupan en el navegador en modo sample).")
	if args.size() > 0:
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, "  "))
	quit()


func _measure(label: String) -> void:
	var audio: Dictionary = _audio_loaded()
	rows.append({
		"momento": label,
		"textura_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"estatica_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"audio_n": audio["n"],
		"audio_pcm_mb": audio["pcm"] / 1048576.0,
	})


## Los AudioStreamWAV que están en la caché de recursos ahora (cargados), y su tamaño decodificado.
func _audio_loaded() -> Dictionary:
	var n: int = 0
	var pcm: float = 0.0
	for path: String in _wav_paths("res://assets"):
		if not ResourceLoader.has_cached(path):
			continue
		var s: AudioStreamWAV = ResourceLoader.get_cached_ref(path) as AudioStreamWAV
		if s == null:
			continue
		n += 1
		pcm += s.get_length() * s.mix_rate * (2 if s.stereo else 1) * 4.0
	return {"n": n, "pcm": pcm}


func _wav_paths(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in ResourceLoader.list_directory(dir):
		var p: String = dir.path_join(f)
		if f.ends_with("/"):
			out.append_array(_wav_paths(p.trim_suffix("/")))
		elif f.ends_with(".wav"):
			out.append(p)
	return out


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
