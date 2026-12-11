extends "res://tests/test_base.gd"
## @lento
## M5.4b: el cierre de la zona 1 en la aldea (historia.md §11.11; lo de Elías es PROPUESTA en docs/decisiones-m5.md).
## Vencido el Rey, el "Ahora:" dice volver; al llegar a la aldea se hace de noche y pasa la fiesta (Clara y el silencio
## de la cueva, el brindis de Simón y lo que dice afuera); después el "Ahora:" y la brújula apuntan a Elías, que abre
## "La flor de luna"; hecha, el "Ahora:" final (la Hondonada). Nunca queda "Llegar al piso 6", que no existe.

var main: Main


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _real(s: float) -> void:
	await create_timer(s, true, false, true).timeout


## Pasa todas las pantallas del diálogo abierto y devuelve sus textos.
func _read_all() -> Array[String]:
	var seen: Array[String] = []
	for i: int in 20:
		if not main.dialog.is_open():
			break
		seen.append(main.dialog.speaker() + ": " + main.dialog.text())
		main.dialog.press(0)
		await _frames(2)
	return seen


func _initialize() -> void:
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	Progress.new_game()
	Progress.hero = {"cuerpo": "chica", "nombre": "Alma"}
	Progress.deepest = 5
	Progress.kills["boss"] = 1
	Progress.story = {"etapa": "libre", "rey": 1}
	Progress.hour = 14.0

	_section("vencido el Rey")
	_check_eq(Story.now_text(true), tr("NOW_KING_PARTY_SHORT"), "\"Ahora:\" volver a la aldea")
	_check(not Story.now_text(true).contains("6"), "nada de \"Llegar al piso 6\"")
	_check_eq(Clock.seals(), 1, "un sello roto")
	_check(Clock.night_hours(Clock.seals()) > Clock.night_hours(0), "la noche dura más")

	_section("la fiesta")
	main.go_to("aldea")
	await _real(2.2)
	_check(main.dialog.is_open(), "al llegar, la escena")
	_check(Progress.hour >= 21.0, "esa noche")
	var lines: Array[String] = await _read_all()
	var all: String = "\n".join(lines)
	_check(all.contains(tr("STORY_KING_PARTY_1")), "en la posada El Farol, Bruno canta")
	_check(all.contains(tr("STORY_KING_PARTY_2")), "Leo hace del Rey con una olla")
	_check(all.contains(tr("NPC_VILLAGER_F") + ": " + tr("STORY_KING_PARTY_3")), "Clara: ni un ruido de la cueva")
	_check(all.contains(tr("NPC_SIMON") + ": " + tr("STORY_KING_PARTY_4") % "Alma"), "Simón brinda por vos, con tu nombre")
	_check(all.contains(tr("STORY_KING_PARTY_6")), "y afuera, bajito, lo que no le dice a nadie")
	_check_eq(int(Progress.story.get("rey", 0)), 2, "la fiesta queda vista")
	_check(not main.dialog.is_open(), "y la escena termina")

	_section("después, Elías")
	_check_eq(Story.now_text(true), tr("NOW_KING_ELIAS_SHORT"), "\"Ahora:\" hablar con Don Elías")
	_check_eq(Story.target(), "npc:anciano", "la brújula lo señala")
	_check_eq(Story.marked_npc(), "anciano", "con el \"!\" de historia")
	main.go_to("aldea")
	await _real(2.2)
	_check(not main.dialog.is_open(), "la fiesta no se repite")
	main.talk("anciano")
	await _frames(2)
	lines = await _read_all()
	all = "\n".join(lines)
	_check(all.contains(tr("STORY_KING_ELIAS_2")), "los que velan abajo: uno ya cayó")
	_check(all.contains(tr("Q_MOON_INTRO_1")), "y el favor: la flor de luna")
	_check_eq(int(Progress.story.get("rey", 0)), 3, "Elías ya lo sabe")
	_check(Quests.is_active("flor"), "\"La flor de luna\" empieza")
	_check_eq(Story.now_text(true), tr("NOW_MOONFLOWER_SHORT"), "\"Ahora:\" buscar la flor de luna")
	_check_eq(Story.marked_npc(), "", "sin \"!\" de historia")

	_section("el final de la zona 1")
	Progress.quests["flor"]["hecha"] = true
	_check(Quests.is_done("flor"), "con la flor llevada")
	_check_eq(Story.now_text(true), tr("NOW_ZONE1_DONE_SHORT"), "\"Ahora:\" explorar la Hondonada (existe)")
	_check(Story.side_open(), "el juego abierto sigue abierto: misiones, tablero y pesca")
	_finish()
