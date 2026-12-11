extends SceneTree
## Pega dos capturas lado a lado (para comparar antes y después).
## Uso: godot --headless --path . --script res://tools/lado_a_lado.gd -- <izquierda.png> <derecha.png> <salida.png>
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var i1 := Image.load_from_file(a[0]); var i2 := Image.load_from_file(a[1])
	i1.convert(Image.FORMAT_RGBA8); i2.convert(Image.FORMAT_RGBA8)
	var img := Image.create(i1.get_width() + i2.get_width() + 8, i1.get_height(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0.08, 0.07, 0.1))
	img.blit_rect(i1, Rect2i(Vector2i.ZERO, i1.get_size()), Vector2i.ZERO)
	img.blit_rect(i2, Rect2i(Vector2i.ZERO, i2.get_size()), Vector2i(i1.get_width() + 8, 0))
	img.save_png(a[2])
	quit()
