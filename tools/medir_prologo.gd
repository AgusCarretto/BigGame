extends SceneTree
## Cuánto tarda en arrancar el prólogo (R2.6): desde que se agrega hasta el primer cuadro dibujado y hasta que
## suena la voz. Uso (sin guardado): godot --path . --windowed --script res://tools/medir_prologo.gd -- [idioma]
## Con "prefetch" como segundo argumento, antes pide la carga en segundo plano como el título y espera 1,5 s.
## Corre cinco veces y muestra la mediana. La primera vez de la sesión carga desde disco; las otras, de caché.


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		TranslationServer.set_locale(args[0])
	if args.size() > 1 and args[1] == "prefetch":
		Prologue.prefetch()
		var until: int = Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < until:
			await process_frame
	var firsts: Array[float] = []
	var voices: Array[float] = []
	var builds: Array[float] = []
	for i: int in 5:
		var t0: int = Time.get_ticks_usec()
		var p: Prologue = Prologue.new()
		root.add_child(p)
		var t_built: int = Time.get_ticks_usec()
		await process_frame
		await process_frame
		var t_first: int = Time.get_ticks_usec()
		var voice: AudioStreamPlayer = p.find_children("*", "AudioStreamPlayer", true, false)[0] if not p.find_children("*", "AudioStreamPlayer", true, false).is_empty() else null
		var guard: int = 0
		while voice and not voice.playing and guard < 600:
			guard += 1
			await process_frame
		var t_voice: int = Time.get_ticks_usec()
		builds.append((t_built - t0) / 1000.0)
		firsts.append((t_first - t0) / 1000.0)
		voices.append((t_voice - t0) / 1000.0)
		print("vez %d: armado %.1f ms, primer cuadro %.1f ms, voz %.1f ms" % [i + 1, builds[-1], firsts[-1], voices[-1]])
		p.queue_free()
		await process_frame
	var first: Array[float] = [builds[0], firsts[0], voices[0]]
	builds.sort()
	firsts.sort()
	voices.sort()
	print("mediana: armado %.1f ms, primer cuadro %.1f ms, voz %.1f ms (primera vez: %.1f / %.1f / %.1f)" % [builds[2], firsts[2], voices[2], first[0], first[1], first[2]])
	quit()
