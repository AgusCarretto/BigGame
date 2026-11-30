extends SceneTree
## Achica las imágenes JPG de una carpeta a 1920×1080 como máximo (sin agrandar) y las guarda en JPG calidad 85.
## Uso: godot --headless --path . --script res://tools/achicar_imagenes.gd -- assets/prologo
func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	for f: String in DirAccess.get_files_at("res://" + dir):
		if not f.get_extension().to_lower() in ["jpg", "jpeg"]:
			continue
		var path: String = ProjectSettings.globalize_path("res://%s/%s" % [dir, f])
		var img := Image.load_from_file(path)
		var before := img.get_size()
		var k: float = minf(1.0, minf(1920.0 / before.x, 1080.0 / before.y))
		if k < 1.0:
			img.resize(int(round(before.x * k)), int(round(before.y * k)), Image.INTERPOLATE_LANCZOS)
		img.save_jpg(path, 0.85)
		print("%s: %s -> %s, %d KB" % [f, before, img.get_size(), FileAccess.get_file_as_bytes(path).size() / 1024])
	quit()
