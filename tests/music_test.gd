extends "res://tests/test_base.gd"
## La música no se corta en el celular: en la web se toca como "sample" (el navegador la reproduce ya decodificada);
## en modo stream, sin hilos, la mezcla corre en el hilo principal y un cuadro lento la deja sin datos.
## En sample no se respeta loop_offset, así que ningún tema del catálogo lo usa.


func _initialize() -> void:
	var audio_script: GDScript = load("res://core/audio.gd")
	_check_eq(audio_script.music_playback_type(true), AudioServer.PLAYBACK_TYPE_SAMPLE, "en la web, la música va en modo sample")
	_check_eq(audio_script.music_playback_type(false), AudioServer.PLAYBACK_TYPE_STREAM, "en la PC, en modo stream")
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json"))
	for id: String in catalog.get("music", {}):
		var entry: Variant = catalog["music"][id]
		_check(not (entry is Dictionary and (entry as Dictionary).has("loop_offset")), "el tema '%s' no usa loop_offset (en la web no anda)" % id)
	var audio: Node = root.get_node_or_null("Audio")
	if audio != null:
		for p: AudioStreamPlayer in audio.find_children("Music*", "AudioStreamPlayer", true, false):
			_check_eq(p.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, "%s usa stream fuera de la web" % p.name)
	_finish()
