extends "res://tests/test_base.gd"
## El reloj de la región (data/dia.json): 1 hora del juego son 40 s; la noche es de 20 a 5 (9 h) y se alarga 24 min
## por sello hasta 13 h; el ambiente nunca baja del 55% de brillo; volver de la mazmorra suma 2 h por piso (como
## mínimo hasta el mediodía, como máximo hasta la mañana siguiente); dormir lleva a las 6.


func _initialize() -> void:
	Progress.new_game()
	_section("hora y días")
	_check_eq(Progress.hour, 8.0, "una partida nueva empieza a las 8")
	Clock.advance(40.0)
	_check(is_equal_approx(Progress.hour, 9.0), "40 s reales son una hora")
	Clock.set_hour(23.5)
	Clock.advance(60.0)
	_check(is_equal_approx(Progress.hour, 1.0) and Progress.day == 2, "pasada la medianoche es el día 2")
	_check_eq(Clock.text(13.75), "13:45", "el texto de la hora")

	_section("noche")
	_check(is_equal_approx(Clock.night_hours(0), 9.0), "la noche dura 9 h")
	_check(is_equal_approx(Clock.night_hours(10), 13.0), "con los diez sellos, 13 h")
	_check_eq(Clock.night(12.0), 0.0, "al mediodía no es de noche")
	_check_eq(Clock.night(0.0), 1.0, "a medianoche, sí")
	_check(Clock.night(19.5) > 0.0 and Clock.night(19.5) < 1.0, "al atardecer, de a poco")
	_check(Clock.night(19.0, 10) > Clock.night(19.0, 0), "con sellos rotos anochece antes")
	var darkest: float = 1.0
	for seals: int in [0, 5, 10]:
		for i: int in 96:
			darkest = minf(darkest, Clock.ambient(i / 4.0, seals).v)
	_check(darkest >= 0.55 - 0.001, "el ambiente nunca baja del 55%% (mínimo %.2f)" % darkest)
	var noon: Color = Clock.ambient(12.0)
	var dusk: Color = Clock.ambient(19.0)
	var midnight: Color = Clock.ambient(0.0)
	_check(noon.v > 0.95, "al mediodía, luz plena")
	_check(dusk.r > dusk.b, "atardecer naranja")
	_check(midnight.b > midnight.r, "noche azul violácea")

	_section("volver de la mazmorra y dormir")
	Progress.day = 1
	Clock.set_hour(8.0)
	Clock.after_dungeon(1)
	_check_eq(Progress.hour, 12.0, "de mañana, un piso: hasta el mediodía (como mínimo)")
	Clock.set_hour(14.0)
	Clock.after_dungeon(3)
	_check_eq(Progress.hour, 20.0, "a las 14, tres pisos: las 20")
	Clock.set_hour(22.0)
	var day: int = Progress.day
	Clock.after_dungeon(10)
	_check(Progress.hour == 6.0 and Progress.day == day + 1, "nunca más allá de la mañana siguiente")
	Clock.set_hour(21.0)
	day = Progress.day
	Clock.sleep()
	_check(Progress.hour == 6.0 and Progress.day == day + 1, "dormir: a las 6 del día siguiente")
	Clock.set_hour(3.0)
	day = Progress.day
	Clock.sleep()
	_check(Progress.hour == 6.0 and Progress.day == day, "de madrugada, a las 6 del mismo día")
	_check(Progress.to_dict().has("dia"), "el día se guarda con la partida")
	_finish()
