extends SceneTree
## R3.11b: cuánto traba entrar a la casa al terminar el prólogo (armar Main en partida nueva, con la creación de
## personaje) y en qué se va el tiempo. Sin guardado (no toca la partida). Mide en reloj real:
## - cargar la escena (ya cargada en el juego: Boot la pide al arrancar), instanciarla y agregarla (Main._ready);
## - cada cuadro que sigue, hasta que se dibujan 20 (ahí entran los shaders que se compilan al dibujar por primera vez);
## - el cuadro más largo y la suma de lo que pasa de 50 ms.
## Con --precarga, antes carga de a poco lo de data/precarga.json (EntryPreload), como hace Boot durante el prólogo.
## Uso: godot --path . --windowed --resolution 1560x720 --script res://tools/medir_entrada.gd -- [--precarga] [salida.json]
## (con --windowed se dibuja de verdad; headless solo mide el armado).

const FRAMES: int = 20

var _pre: Array[int] = []
var _post: Array[int] = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var pre: bool = args.has("--precarga")
	var rest: PackedStringArray = []
	for a: String in args:
		if a != "--precarga":
			rest.append(a)
	var out_path: String = rest[0] if rest.size() > 0 else ""
	Main.ask_for_hero = true
	Main.fresh_start = true
	Main.awakening = true
	# El árbol tiene que estar andando para que add_child corra _ready ahí mismo.
	await process_frame
	if pre:
		load("res://game/main.tscn")
		EntryPreload.start("casa")
		while EntryPreload.pending() > 0:
			EntryPreload.step()
			await process_frame
		await process_frame
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre.append(Time.get_ticks_usec()))
	RenderingServer.frame_post_draw.connect(func() -> void: _post.append(Time.get_ticks_usec()))
	var t0: int = Time.get_ticks_usec()
	var scene: PackedScene = load("res://game/main.tscn")
	var t1: int = Time.get_ticks_usec()
	var main: Node = scene.instantiate()
	var t2: int = Time.get_ticks_usec()
	root.add_child(main)
	var t3: int = Time.get_ticks_usec()
	var frames: Array[float] = []
	var last: int = t3
	for i: int in FRAMES:
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	var long: float = 0.0
	var worst: float = 0.0
	for f: float in frames:
		worst = maxf(worst, f)
		if f > 50.0:
			long += f
	# Primer cuadro: lógica (lo diferido, como Main.restart, que arma el lugar) y dibujo (shaders que se compilan).
	var logic: float = (_pre[0] - t3) / 1000.0 if _pre.size() > 0 else -1.0
	var draw: float = (_post[0] - _pre[0]) / 1000.0 if _post.size() > 0 and _pre.size() > 0 else -1.0
	var draw2: float = (_post[1] - _pre[1]) / 1000.0 if _post.size() > 1 and _pre.size() > 1 else -1.0
	var report: Dictionary = {
		"precarga": pre,
		"cuadro1_logica_ms": logic,
		"cuadro1_dibujo_ms": draw,
		"cuadro2_dibujo_ms": draw2,
		"cargar_ms": (t1 - t0) / 1000.0,
		"instanciar_ms": (t2 - t1) / 1000.0,
		"ready_ms": (t3 - t2) / 1000.0,
		"cuadros_ms": frames,
		"cuadro_mas_largo_ms": worst,
		"cuadros_largos_ms": long,
		"total_hasta_cuadro_%d_ms" % FRAMES: (last - t0) / 1000.0,
		"texturas_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
	}
	print(JSON.stringify(report, "\t"))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "\t"))
	quit()
