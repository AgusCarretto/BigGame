extends SceneTree
## R3.11b: arma data/precarga.json, la lista de texturas que EntryPreload carga de a poco durante el final del prólogo.
## Arma Main como al terminar el prólogo (partida nueva, tu casa y la creación de personaje), espera unos cuadros y
## anota cada PNG de assets/ que entró a la caché y no estaba antes (main.tscn ya está cargada, como en el juego).
## Sin guardado (no toca la partida). Va con ventana: así también se cargan los mapas de normales de la luz.
## Uso: godot --path . --windowed --resolution 1560x720 --script res://tools/precarga.gd

const OUT: String = "res://data/precarga.json"
const FRAMES: int = 12

var _files: PackedStringArray = []


func _initialize() -> void:
	await process_frame
	_walk("res://assets")
	Main.ask_for_hero = true
	Main.fresh_start = true
	Main.awakening = true
	var scene: PackedScene = load("res://game/main.tscn")
	var before: Dictionary = {}
	for f: String in _files:
		if ResourceLoader.has_cached(f):
			before[f] = true
	var main: Node = scene.instantiate()
	root.add_child(main)
	for i: int in FRAMES:
		await process_frame
	var casa: Array[String] = []
	for f: String in _files:
		if ResourceLoader.has_cached(f) and not before.has(f):
			casa.append(f)
	casa.sort()
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"_nota": "R3.11b: lo genera tools/precarga.gd; lo usa EntryPreload.", "casa": casa}, "\t") + "\n")
	file.close()
	print("precarga: %d texturas para la casa en %s" % [casa.size(), OUT])
	quit()


func _walk(dir: String) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() == "png":
			_files.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_walk(dir.path_join(d))
