extends "res://tests/test_base.gd"
## R3.7c: en los pisos 1 a 3 (antes del dash) todo ataque se puede evitar caminando. Para cada ataque de cada enemigo
## de esos pisos, con sus números del piso (Difficulty.scaled: la agresividad acorta los avisos), el aviso tiene que
## alcanzar para salir de su alcance caminando desde parado (aceleración y velocidad del jugador sin Agilidad), más un
## tiempo de reacción. "desde": dónde está el jugador cuando empieza el aviso (0 = encima, en los ataques que caen
## donde estaba; si no, cuerpo contra cuerpo).

const REACTION: float = 0.1
## Margen mínimo, aparte de la reacción: nada se evita "por un pelo".
const MARGIN: float = 0.05
## [enemigo, ataque, claves del aviso (se suman), alcance (clave o número), extra al alcance, desde, pisos]
const ATTACKS: Array = [
	["skeleton", "tajo", ["windup"], "attack_range", 0.0, 14.0, [1, 2, 3]],
	["bat", "picada", ["windup", "viaje"], "contact_radius", 7.0, 0.0, [1, 2, 3]],
	["slime", "salto", ["crouch", "hop_time"], "land_radius", 0.0, 0.0, [1, 2, 3]],
	["babita", "salto", ["crouch", "hop_time"], "land_radius", 0.0, 0.0, [2]],
	["capitan", "tajo", ["tajo_aviso"], "tajo_alcance", 0.0, 16.0, [1]],
	["capitan", "golpe", ["golpe_aviso"], "golpe_radio", 0.0, 16.0, [1]],
	["capitan", "embestida", ["embestida_aviso"], 9.0, 7.0, 0.0, [1]],
	["reina", "salto", ["crouch", "hop_time"], "land_radius", 0.0, 0.0, [2]],
	["reina", "salto grande", ["salto_grande_aviso", "salto_grande_tiempo"], "salto_grande_radio", 0.0, 0.0, [2]],
	["gusano", "sale", ["aviso"], "sale_radio", 0.0, 0.0, [3]],
	["gusano", "mordida", ["windup"], "morder_alcance", 4.0, 12.0, [3]],
	["gusano_grande", "sale (enojado)", ["aviso_enojado"], "sale_radio", 0.0, 0.0, [3]],
	["gusano_grande", "mordida", ["windup"], "morder_alcance", 4.0, 14.0, [3]],
	["gusano_grande", "piedra", ["piedra_tiempo"], "piedra_radio", 7.0, 0.0, [3]],
]


func _initialize() -> void:
	var p: Dictionary = CombatData.player()["player"]
	var accel: float = float(p["accel"])
	var vmax: float = float(p["speed"])
	_section("todo se evita caminando en los pisos 1 a 3")
	var worst: float = 99.0
	for a: Array in ATTACKS:
		for n: int in a[6]:
			var cfg: Dictionary = Difficulty.scaled(CombatData.enemy(a[0]), a[0], n)
			var warn: float = 0.0
			for k: String in a[2]:
				if k == "viaje":
					warn += float(cfg["orbit_radius"]) / float(cfg["dive_speed"])
				else:
					warn += float(cfg[k])
			var reach: float = (float(cfg[a[3]]) if a[3] is String else float(a[3])) + float(a[4])
			var need: float = escape_time(maxf(0.0, reach - float(a[5])) + 1.0, accel, vmax) + REACTION
			worst = minf(worst, warn - need)
			_check(warn >= need + MARGIN, "piso %d, %s %s: aviso %.2f s, salir caminando %.2f s" % [n, a[0], a[1], warn, need])
	_check(worst >= MARGIN, "el más justo deja %.2f s de margen" % worst)
	_section("el dash no se pide antes")
	var hab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/habilidades.json"))
	var teacher: String = str(hab["dash"]["aprende_al_vencer"])
	var floor3: Array = []
	for a: Array in ATTACKS:
		if (a[6] as Array).has(3) and not floor3.has(a[0]):
			floor3.append(a[0])
	_check(floor3.has(teacher), "lo enseña un enemigo del piso 3 (%s): los pisos 1 a 3 se juegan sin dash" % teacher)
	_finish()


## Segundos para recorrer `d` px desde parado, acelerando hasta la velocidad máxima.
static func escape_time(d: float, accel: float, vmax: float) -> float:
	var ramp: float = vmax * vmax / (2.0 * accel)
	if d <= ramp:
		return sqrt(2.0 * d / accel)
	return vmax / accel + (d - ramp) / vmax
