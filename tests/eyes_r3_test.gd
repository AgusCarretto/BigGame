extends "res://tests/test_base.gd"
## R3.6a, lo que salió de los ojos nuevos R3 (docs/revision/ojos-nuevos-r3.md): el "Ahora:" no se dibuja encima de un
## panel, los globos se van al abrir un diálogo, el cartel de victoria no tapa los botones (dos renglones si no entra),
## los avisos esperan el remate de un jefe y los primeros días no llueve.


func _initialize() -> void:
	Main.ask_for_hero = false
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.4)

	_section("El \"Ahora:\" no queda encima de un panel")
	main.toast.show_text("Ahora: algo", Color.WHITE, true)
	var label: Label = main.toast.get_child(1)
	_check(label.visible, "sin panel abierto se ve")
	main.inventory.open()
	await _real(0.1)
	_check(not label.visible, "con la pantalla de personaje abierta, no")
	main.inventory.close()
	await _real(0.1)
	_check(label.visible, "al cerrarla vuelve")
	main.inventory.open()
	main.toast.show_text("Te falta oro", Color.WHITE)
	await _real(0.1)
	_check(label.visible, "un aviso común sí se ve sobre un panel (la tienda avisa así)")
	main.inventory.close()

	_section("Los globos se van al abrir un diálogo")
	var bubble := SpeechBubble.new()
	main.room.add_child(bubble)
	bubble.say("Hola")
	await _real(0.2)
	_check(bubble.is_showing(), "el globo se ve")
	main.dialog.open("Simón", "simon", "Bueno. Acá es.", [])
	await _real(0.1)
	_check(not bubble.is_showing(), "con el diálogo abierto, el globo se fue")
	main.dialog.close()

	_section("Cartel de victoria arriba y en dos renglones si no entra")
	var short := VictoryBanner.show_on(main.hud, tr("CAPTAIN_DEFEATED"))
	_check_eq(short.lines().size(), 1, "uno corto va en un renglón")
	var long := VictoryBanner.show_on(main.hud, tr("KNIGHT_DEFEATED"))
	_check_eq(long.lines().size(), 2, "\"%s\" va en dos" % tr("KNIGHT_DEFEATED"))
	_check(VictoryBanner.Y < 180.0, "arriba del centro, lejos de los botones táctiles")

	_section("Los avisos esperan el remate de un jefe")
	main.call("_hold_messages", "mensajes")
	_check(main.quiet(), "durante el remate, silencio")
	_check(main.player.get_health().is_invulnerable(), "y al jugador no le pegan")

	_section("Los primeros días no llueve")
	Weather.forced = ""
	_check_eq(Weather.of_day(1), "despejado", "día 1")
	_check_eq(Weather.of_day(2), "despejado", "día 2")
	main.queue_free()
	await _real(0.2)
	_finish()


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
