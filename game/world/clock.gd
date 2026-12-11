class_name Clock
## El reloj de la región (data/dia.json): la hora vive en Progress (hour, day) y se guarda con la partida. Corre solo
## en la región (la aldea), nunca en interiores ni en la mazmorra. Da el color del ambiente para cada hora (con la
## noche estirada por los sellos rotos) y cuánto es "de noche" para prender faroles, ventanas y luciérnagas.

const DATA_PATH: String = "res://data/dia.json"

static var _cfg: Dictionary = {}
static var _colors: Gradient


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _cfg


## Avanza el reloj `seconds` segundos reales.
static func advance(seconds: float) -> void:
	set_hour(Progress.hour + seconds / float(cfg()["segundos_por_hora"]))


## Pone la hora (pasar de las 24 suma un día).
static func set_hour(h: float) -> void:
	while h >= 24.0:
		h -= 24.0
		Progress.day += 1
	Progress.hour = maxf(0.0, h)


## Cuánto dura la noche con `seals` sellos rotos (horas).
static func night_hours(seals: int) -> float:
	return 24.0 - float(cfg()["anochecer"]) + float(cfg()["amanecer"]) + seals * float(cfg()["noche_extra_por_sello"])


## La hora de un día "normal" equivalente a `h` con la noche estirada: los colores siempre se leen ahí.
static func solar(h: float, seals: int = 0) -> float:
	var e: float = seals * float(cfg()["noche_extra_por_sello"])
	var dusk0: float = float(cfg()["anochecer"])
	var dawn0: float = float(cfg()["amanecer"])
	var dusk: float = dusk0 - e / 2.0
	var dawn: float = dawn0 + e / 2.0
	if h >= dawn and h < dusk:
		return dawn0 + (h - dawn) * (dusk0 - dawn0) / (dusk - dawn)
	var into: float = fposmod(h - dusk, 24.0)
	return fposmod(dusk0 + into * (24.0 - dusk0 + dawn0) / (24.0 - dusk + dawn), 24.0)


## Color del ambiente a la hora `h` (nunca por debajo del brillo mínimo).
static func ambient(h: float, seals: int = 0) -> Color:
	if _colors == null:
		_colors = Gradient.new()
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		for stop: Array in cfg()["colores"]:
			offs.append(float(stop[0]) / 24.0)
			cols.append(Color(stop[1]))
		_colors.offsets = offs
		_colors.colors = cols
	var c: Color = _colors.sample(solar(h, seals) / 24.0)
	var floor_v: float = float(cfg()["brillo_minimo"])
	if c.v < floor_v:
		c.v = floor_v
	return c


## 0 de día, 1 de noche, con una rampa de una hora y media al atardecer y al amanecer.
static func night(h: float, seals: int = 0) -> float:
	var s: float = solar(h, seals)
	var dusk: float = float(cfg()["anochecer"])
	var dawn: float = float(cfg()["amanecer"])
	if s >= dusk - 1.5 and s < dusk:
		return (s - (dusk - 1.5)) / 1.5
	if s >= dawn and s < dawn + 1.5:
		return 1.0 - (s - dawn) / 1.5
	return 1.0 if (s >= dusk or s < dawn) else 0.0


## "08:00".
static func text(h: float) -> String:
	return "%02d:%02d" % [int(h) % 24, int(fmod(h, 1.0) * 60.0)]


## Al volver de la mazmorra: 2 horas por piso bajado, como mínimo hasta el mediodía y como máximo hasta la mañana
## siguiente.
static func after_dungeon(floors: int) -> void:
	var start: float = Progress.hour
	var h: float = start + floors * float(cfg()["horas_por_piso"])
	h = maxf(h, float(cfg()["volver_minimo"])) if start < float(cfg()["volver_minimo"]) else h
	h = minf(h, 24.0 + float(cfg()["volver_maximo_dia_siguiente"]))
	set_hour(h)


## Dormir en tu cama: a las 6 del día siguiente (o de hoy, si es de madrugada).
static func sleep() -> void:
	var wake: float = float(cfg()["despertar"])
	set_hour(wake if Progress.hour < wake else 24.0 + wake)


## Sellos rotos hasta ahora (un jefe por zona de 5 pisos): alargan la noche.
static func seals() -> int:
	# M5.4b: un sello por jefe de zona vencido (por ahora, el Rey Esqueleto de la zona 1). Antes contaba los pisos.
	return 1 if int(Progress.story.get("rey", 0)) > 0 else 0
