class_name Boot
extends Node
## Escena principal: el inicio del juego. Carga (con barra) → título → prólogo (solo en partida nueva) → Main.
## En partida nueva Main abre la creación de personaje dentro de tu casa y, al terminarla, el despertar: Simón
## tirando piedritas a la ventana (historia.md §11.2). Continuar va directo a Main con la partida guardada.

const MAIN_SCENE: String = "res://game/main.tscn"
## La carga se ve al menos esto, aunque termine antes (si no, es un parpadeo).
const MIN_LOADING: float = 0.9

var loading: LoadingScreen
var title: TitleScreen
var prologue: Prologue
var _main_scene: PackedScene
## R3.11b: los shaders de la casa, mientras se ve el logo del final del prólogo.
var _warmup: ShaderWarmup
var _warmed: bool = false
var _t: float = 0.0


func _ready() -> void:
	# R3.10a: el título de la ventana (en la web, el de la pestaña) con el nombre del juego en su idioma.
	GameTitle.apply_window_title()
	loading = LoadingScreen.new()
	add_child(loading)
	ResourceLoader.load_threaded_request(MAIN_SCENE)
	WebShell.step("carga")


func _process(delta: float) -> void:
	_preload_entry()
	if loading == null:
		return
	_t += delta
	if _main_scene == null:
		var p: Array = []
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(MAIN_SCENE, p)
		loading.progress = float(p[0]) if not p.is_empty() else 0.0
		match status:
			ResourceLoader.THREAD_LOAD_LOADED:
				_main_scene = ResourceLoader.load_threaded_get(MAIN_SCENE)
				WebShell.step("escena")
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_main_scene = load(MAIN_SCENE)
	else:
		loading.progress = 1.0
		if _t >= MIN_LOADING and loading.shown() >= 0.99:
			show_title()


## R3.11b: desde el último plano del prólogo (o al saltarlo), las texturas de la casa se cargan de a poco
## (EntryPreload) y, con el logo quieto, se compilan los shaders de la casa (ShaderWarmup), así armar Main al final no
## hace todo en un mismo cuadro.
func _preload_entry() -> void:
	if prologue == null or not is_instance_valid(prologue):
		return
	if EntryPreload.place() == "" and prologue.time() >= prologue.frame_start(prologue.frame_count() - 1):
		EntryPreload.start("casa")
	if EntryPreload.place() != "":
		EntryPreload.step()
	# Con las texturas cargadas y el logo entero y quieto, los shaders de la casa (ShaderWarmup), una tanda por cuadro.
	if _warmed or EntryPreload.place() == "" or EntryPreload.pending() > 0 or not prologue.logo_still():
		return
	if _warmup == null:
		_warmup = ShaderWarmup.new()
		add_child(_warmup)
	elif _warmup.step():
		_warmup.queue_free()
		_warmup = null
		_warmed = true


## La partida guardada tal como está en el archivo ({} si no hay).
func saved_game() -> Dictionary:
	var save: Node = get_node_or_null("/root/Save")
	return save.call("loaded_section", Progress.SAVE_SECTION) if save else {}


func show_title() -> void:
	if loading:
		loading.queue_free()
		loading = null
	var saved: Dictionary = saved_game()
	# R3.7a: una partida de una versión anterior no se puede seguir: el título lo avisa y solo ofrece empezar.
	var old: bool = Progress.has_saved_hero(saved) and not Progress.is_current(saved)
	var has_hero: bool = Progress.has_saved_hero(saved) and not old
	title = TitleScreen.new()
	title.setup(float(saved.get("hora", Progress.START_HOUR)) if has_hero else Progress.START_HOUR, has_hero)
	title.old_save = old
	title.new_game.connect(start_new)
	title.continue_game.connect(continue_game)
	add_child(title)
	_music("aldea")
	WebShell.step("titulo")


func start_new() -> void:
	if title:
		title.queue_free()
		title = null
	prologue = Prologue.new()
	prologue.finished.connect(_after_prologue)
	add_child(prologue)
	WebShell.step("prologo")


func continue_game() -> void:
	# Lo que el título pidió por adelantado para el prólogo no se va a usar: que no quede en memoria.
	Prologue.drop_prefetch()
	Main.fresh_start = false
	Main.awakening = false
	_enter_main()


func _after_prologue() -> void:
	prologue = null
	Main.fresh_start = true
	Main.awakening = true
	Main.ask_for_hero = true
	_enter_main()


func _enter_main() -> void:
	if _main_scene == null:
		_main_scene = load(MAIN_SCENE)
	get_tree().change_scene_to_packed.call_deferred(_main_scene)


func _music(id: String) -> void:
	var audio: Node = get_node_or_null("/root/Audio")
	if audio:
		audio.call("play_music", id)
