extends "res://tests/test_base.gd"
## R3.11a, canon de los sellos (opción A; docs/diseno/historia.md §2): son diez sellos abajo, uno por fundador. A la
## piedra de la boca nadie la llama sello: es "la piedra". Recién la página arrancada revela que también lo era (el
## undécimo, el de Amparo). Ningún texto visible antes de esa página llama sello a la piedra ni deja contar once sellos.
## Las lecturas de la mazmorra cuentan once personas, no sellos: quedan como estaban.

## Los únicos textos que pueden decir "sello" o "seal": el nombre del juego, los diez sellos de abajo del prólogo y el
## altar del bosque (R3.12c), que los tiene tallados: son diez.
## Uno nuevo tiene que sumarse acá a conciencia (y no puede ser la piedra).
const SEAL_OK: Array[String] = ["GAME_NAME", "GAME_SHORT", "PROLOGUE_2_1", "ALTAR_LOOK"]
## Las claves de la página arrancada (zona 10; todavía no existen) son las únicas que pueden revelar el undécimo.
const AFTER_PAGE_PREFIX: String = "TORN_PAGE_"
## Los textos que hablan de la piedra de la boca (y tienen que llamarla "piedra").
const STONE_KEYS: Array[String] = ["PROLOGUE_4_2", "STORY_Z1_04", "STORY_Z1_05", "MOUTH_STONE_LOOK"]


func _initialize() -> void:
	var rows: Dictionary = _csv()
	_check(rows.size() > 500, "se leyó el CSV (%d claves)" % rows.size())
	var seal := RegEx.create_from_string("(?i)\\b(sell[oa]s?|sellad\\w*|seals?|sealed)\\b")
	var count_eleven := RegEx.create_from_string("(?i)(primer sello|first seal|undécimo sello|eleventh seal|once sellos|eleven seals|sello once|seal eleven|el sello se|the seal (broke|cracked|split)|sello de piedra se|stone seal)")

	_section("solo el nombre y los diez de abajo dicen sello")
	var extra: Array[String] = []
	for key: String in rows:
		if key.begins_with(AFTER_PAGE_PREFIX) or key in SEAL_OK:
			continue
		var t: PackedStringArray = rows[key]
		if seal.search(t[0]) != null or seal.search(t[1]) != null:
			extra.append(key)
	_check_eq(extra, [], "ningún otro texto dice sello o seal")
	for key: String in SEAL_OK:
		_check(rows.has(key), "%s sigue en el CSV" % key)
	_check(String(rows["PROLOGUE_2_1"][1]).contains("sellos") and String(rows["PROLOGUE_2_1"][0]).contains("seals"), "el prólogo nombra los sellos de abajo, en plural")

	_section("la piedra es la piedra")
	for key: String in STONE_KEYS:
		var t: PackedStringArray = rows[key]
		_check(seal.search(t[0]) == null and seal.search(t[1]) == null, "%s no la llama sello" % key)
		_check(t[1].contains("piedra") and t[0].to_lower().contains("stone"), "%s dice piedra / stone" % key)

	_section("nada deja contar once sellos")
	var bad: Array[String] = []
	for key: String in rows:
		if key.begins_with(AFTER_PAGE_PREFIX):
			continue
		var t: PackedStringArray = rows[key]
		if count_eleven.search(t[0]) != null or count_eleven.search(t[1]) != null:
			bad.append(key)
	_check_eq(bad, [], "ni primer sello, ni sello de piedra, ni once sellos")
	# Que la búsqueda funcione: los textos de antes de R3.11a habrían fallado.
	_check(count_eleven.search("Dice que cuando se rompa el primer sello va a nacer") != null, "detecta \"el primer sello\"")
	_check(count_eleven.search("el sello de piedra se partió.") != null, "detecta \"el sello de piedra se partió\"")
	_check(count_eleven.search("The seal broke the night you were born.") != null, "detecta \"the seal broke\"")
	_check(seal.search("Las conté de nuevo") == null and seal.search("Los Diez Sellos") != null, "la búsqueda de sello es por palabra")

	_section("las lecturas de la mazmorra siguen igual")
	_check(String(rows["LORE_P1_LINES"][1]).begins_with("Once rayas"), "las once rayas del piso 1")
	_check(String(rows["LORE_P5_HANDS"][1]).contains("Contás once"), "las once manos del piso 5")
	_finish()


## clave → [en, es], de i18n/textos.csv.
func _csv() -> Dictionary:
	var out: Dictionary = {}
	var f := FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	var header: PackedStringArray = f.get_csv_line()
	var en: int = header.find("en")
	var es: int = header.find("es")
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() > maxi(en, es) and row[0] != "":
			out[row[0]] = PackedStringArray([row[en], row[es]])
	return out
