class_name Progress
## Estado de la partida que sobrevive entre bajadas y se guarda (sección "partida" de Save): oro, pociones,
## pergaminos, piso más profundo, el cofre de guardado, las zonas alcanzadas y la incursión en curso.
## El oro que llevás encima es `banked` más el juntado en la bajada (`run_gold`, que se suma al volver). Al morir
## y volver a la aldea se pierde la bolsa y una parte de todo ese oro; lo del cofre de guardado nunca se pierde.
## Los números salen de data/economia.json.

const ECON_PATH: String = "res://data/economia.json"
const SAVE_SECTION: String = "partida"
const PROG_PATH: String = "res://data/progresion.json"

static var banked: int = 0
static var run_gold: int = 0
static var potions: int = 3
static var deepest: int = 0
## Piso más hondo desde el que se volvió vivo por el portal: la entrada deja empezar en el siguiente.
static var portal_floor: int = 0
## 0 = aldea; 1..N = piso de la mazmorra; -1 = sala de pruebas.
static var floor_number: int = 0

## Materiales guardados y los juntados en esta bajada (se guardan al volver, se pierden al morir): id → cantidad.
static var mats: Dictionary = {}
static var run_mats: Dictionary = {}
## Enemigos vencidos en la mazmorra por tipo (para los hitos) e hitos ya cobrados.
static var kills: Dictionary = {}
static var claimed: Array = []
## Objetos que tenés ({"id", "nivel"}) y cuál está puesto en cada ranura (índice en `items`, -1 = nada).
static var items: Array = []
## Nivel de cuenta: experiencia hacia el próximo nivel, puntos sin repartir y los repartidos por atributo.
static var level: int = 1
static var xp: int = 0
static var points: int = 0
static var spent: Dictionary = {}
## R3.7b: Fuerza, Agilidad y Suerte, en el orden de data/atributos.json (Attributes). Ninguno da vida.
const STATS: Array[String] = ["fuerza", "agilidad", "suerte"]
static var equipped: Dictionary = {}
## R3.7a (docs/decisiones-r3.7.md): los pedazos de corazón que tenés (cada uno con su id de data/progresion.json →
## corazones.pedazos: se consigue una sola vez y no se pierde al morir) y los corazones enteros (corazones.enteros,
## el del Rey). Trofeos de historia (la Corona del Rey: sin estadísticas).
static var heart_pieces: Array = []
static var heart_whole: Array = []
static var trophies: Array = []
## R3.7b: las habilidades aprendidas (ids de data/habilidades.json, como "dash"). No se pierden al morir.
static var skills: Array = []
## R3.8c: las lecturas de la mazmorra ya leídas (ids de data/lecturas.json; Diario > Notas). No se pierden al morir.
static var lore: Array = []
const SLOTS: Array[String] = ["arma", "armadura", "accesorio"]
## Versión de la partida guardada. Las de antes (sin "v" o con una menor) no se adaptan: se descartan al cargar, con
## un aviso en el título (`discarded_old`). Las opciones van en otra sección (Settings) y no se tocan.
## 2: R3.7a, corazones. 3: R3.7b, Fuerza, Agilidad y Suerte (sin Velocidad) y habilidades. 4: R3.7c, el dash se
## aprende (una partida de antes pudo haber vencido al Gusano de Roca sin aprenderlo).
const PARTIDA_V: int = 4
static var discarded_old: bool = false
## El personaje elegido al empezar: {"cuerpo", "nombre", "piel", "pelo", "ropa"}. Vacío = todavía no se creó.
static var hero: Dictionary = {}
## Hora del día en la región (0..24). Una partida nueva empieza a la mañana. La usa la pantalla de título.
static var hour: float = 8.0
## Día de la partida (empieza en 1).
static var day: int = 1
## Secretos de la región (data/secretos.json, game/world/secrets.gd): lo que ya se descubrió y su estado.
## arbol (caja abierta), runas (estanque abierto), baldosa (levantada), gato_dias / gato_ultimo / gato ("casa"),
## bendicion ("lista" hasta bajar, "activa" durante la bajada), simon_dia (día en que entrenaron juntos).
static var secrets: Dictionary = {}
static var _secrets_cfg: Dictionary = {}
## Pesca (data/pesca.json): cuántos de cada pez tenés, el récord de tamaño de cada uno (cm) y las cañas que tenés.
static var fish: Dictionary = {}
static var fish_records: Dictionary = {}
static var rods: Array = []
## Misiones (data/misiones.json, game/quests.gd): estado de cada una (paso, contador, día en que empezó el paso, lo
## juntado, hecha), el tablero del día y los cosméticos ganados.
static var quests: Dictionary = {}
static var board: Dictionary = {}
static var cosmetics: Array = []
## Mazmorra (game/dungeon/dungeon_state.gd): por piso, las puertas abiertas, las salas limpias y visitadas, los cofres
## abiertos y las llaves (las chicas solo sirven en su piso). Lo resuelto queda resuelto para siempre.
static var dungeon: Dictionary = {}
## La incursión en curso (game/dungeon/incursion.gd): semilla, enemigos vencidos y cofres comunes abiertos por piso,
## la bolsa, las veces que reviviste y dónde estás.
static var incursion: Dictionary = {}
## Portal del pergamino abierto: {"lugar": id del piso, "pos": [x, y]} ({} si no hay).
static var portal: Dictionary = {}
## Cofre de guardado (el de tu casa y el de la plaza comparten el mismo): oro, materiales, objetos, pociones y
## pergaminos. Lo que está acá nunca se pierde.
static var storage: Dictionary = {}
## Pergaminos de regreso que llevás.
static var scrolls: int = 0
## Bombas (M5.2): cuántas llevás y cuántas entran en la bolsa (0 = todavía no tenés la bolsa: el cofre grande del
## piso 3). No se pierden al morir.
static var bombs: int = 0
static var bomb_bag: int = 0
## Zonas de la mazmorra alcanzadas además de la 1 (data/zonas.json).
static var zones: Array = []
## La historia (Story): {"etapa": id de data/historia.json}. Partida nueva: el juego abierto ("libre"); el despertar
## la lleva al primer día.
static var story: Dictionary = {"etapa": "libre"}
static var _fish_cfg: Dictionary = {}
const START_HOUR: float = 8.0

static var _econ: Dictionary = {}
static var _prog: Dictionary = {}


static func econ() -> Dictionary:
	if _econ.is_empty():
		_econ = JSON.parse_string(FileAccess.get_file_as_string(ECON_PATH))
	return _econ


static func prog() -> Dictionary:
	if _prog.is_empty():
		_prog = JSON.parse_string(FileAccess.get_file_as_string(PROG_PATH))
	return _prog


static func new_game() -> void:
	hero = {}
	secrets = {}
	fish = {}
	fish_records = {}
	rods = []
	quests = {}
	board = {}
	cosmetics = []
	dungeon = {}
	incursion = {}
	portal = {}
	storage = empty_storage()
	scrolls = 0
	bombs = 0
	bomb_bag = 0
	zones = []
	story = {"etapa": "libre"}
	level = 1
	xp = 0
	points = 0
	spent = empty_spent()
	items = []
	equipped = {"arma": -1, "armadura": -1, "accesorio": -1}
	heart_pieces = []
	heart_whole = []
	trophies = []
	skills = []
	lore = []
	for id: String in prog()["inventario_inicial"]:
		equip(add_item(id))
	mats = {}
	run_mats = {}
	kills = {}
	claimed = []
	banked = int(econ()["oro_inicial"])
	run_gold = 0
	potions = int(econ()["pociones_iniciales"])
	deepest = 0
	portal_floor = 0
	floor_number = 0
	hour = START_HOUR
	day = 1


static func total_gold() -> int:
	return banked + run_gold


## Al volver vivo por el portal: todo el oro de la bajada queda.
static func bank_run() -> int:
	var got: int = run_gold
	banked += run_gold
	run_gold = 0
	for id: String in run_mats:
		mats[id] = int(mats.get(id, 0)) + int(run_mats[id])
	run_mats = {}
	return got


## Al morir y volver a la aldea: se pierde la bolsa (los materiales juntados, los objetos levantados que no tenés
## puestos y las pociones y pergaminos levantados: `bag_potions` y `bag_scrolls`) y una parte del oro que llevás
## encima. El equipo puesto y el cofre de guardado no se tocan. Devuelve lo perdido:
## {"oro", "materiales", "objetos", "pociones", "pergaminos"}.
static func die(bag_potions: int = 0, bag_scrolls: int = 0) -> Dictionary:
	var carried: int = banked + run_gold
	var lost_gold: int = floori(carried * float(econ()["perdida_oro"]))
	banked = carried - lost_gold
	run_gold = 0
	var lost_mats: int = 0
	for id: String in run_mats:
		lost_mats += int(run_mats[id])
	run_mats = {}
	var lost_items: int = remove_items(func(i: int) -> bool: return is_bag_item(i) and not is_equipped(i))
	for it: Dictionary in items:
		it.erase("bolsa")
	var lp: int = mini(bag_potions, potions)
	var ls: int = mini(bag_scrolls, scrolls)
	potions -= lp
	scrolls -= ls
	return {"oro": lost_gold, "materiales": lost_mats, "objetos": lost_items, "pociones": lp, "pergaminos": ls}


static func reach(floor_n: int) -> void:
	deepest = maxi(deepest, floor_n)


static func scroll_price() -> int:
	return int(econ()["pergamino"]["precio"])


static func can_buy_scroll() -> bool:
	return banked >= scroll_price() and scrolls < int(econ()["pergamino"]["max"])


static func buy_scroll() -> bool:
	if not can_buy_scroll():
		return false
	banked -= scroll_price()
	scrolls += 1
	return true


# --- Bombas (M5.2) ---

static func has_bombs() -> bool:
	return bomb_bag > 0


## El cofre grande del piso 3: la bolsa, llena.
static func unlock_bombs() -> void:
	bomb_bag = maxi(bomb_bag, int(econ()["bombas"]["bolsa"]))
	bombs = bomb_bag


## La Bolsa de bombas grande (el cofre del pozo del piso 1): entran más.
static func grow_bomb_bag() -> void:
	bomb_bag = maxi(bomb_bag, int(econ()["bombas"]["bolsa"])) + int(econ()["bombas"]["bolsa_grande"])
	bombs = bomb_bag


## Suma bombas sin pasarse de la bolsa; devuelve cuántas entraron.
static func add_bombs(n: int) -> int:
	var before: int = bombs
	bombs = clampi(bombs + n, 0, bomb_bag)
	return bombs - before


static func bomb_price() -> int:
	return int(econ()["bombas"]["precio"])


static func can_buy_bombs() -> bool:
	return has_bombs() and banked >= bomb_price() and bombs < bomb_bag


static func buy_bombs() -> bool:
	if not can_buy_bombs():
		return false
	banked -= bomb_price()
	add_bombs(int(econ()["bombas"]["paquete"]))
	return true


static func potion_price() -> int:
	return int(econ()["precio_pocion"])


static func can_buy_potion() -> bool:
	return banked >= potion_price() and potions < int(econ()["pociones_max"])


static func buy_potion() -> bool:
	if not can_buy_potion():
		return false
	banked -= potion_price()
	potions += 1
	return true


## Oro que suelta un enemigo en un piso: su rango de data/enemies.json, más un extra por cada piso.
static func gold_for(enemy_cfg: Dictionary, floor_n: int) -> int:
	var r: Array = enemy_cfg.get("gold", [0, 0])
	var base: int = randi_range(int(r[0]), int(r[1]))
	return roundi(base * (1.0 + float(econ()["oro_extra_por_piso"]) * maxi(0, floor_n - 1)))


static func to_dict() -> Dictionary:
	return {"oro": banked, "pociones": potions, "piso_max": deepest, "portal": portal_floor, "materiales": mats.duplicate(), "muertes": kills.duplicate(), "hitos": claimed.duplicate(), "objetos": items.duplicate(true), "puesto": equipped.duplicate(), "nivel": level, "xp": xp, "puntos": points, "repartidos": spent.duplicate(), "personaje": hero.duplicate(), "hora": hour, "dia": day, "secretos": secrets.duplicate(true), "pesca": {"peces": fish.duplicate(), "records": fish_records.duplicate(), "canas": rods.duplicate()}, "misiones": {"estado": quests.duplicate(true), "tablero": board.duplicate(true), "cosmeticos": cosmetics.duplicate()}, "mazmorra": dungeon.duplicate(true), "incursion": incursion.duplicate(true), "portal_abierto": portal.duplicate(true), "guardado": storage.duplicate(true), "pergaminos": scrolls, "bombas": bombs, "bolsa_bombas": bomb_bag, "zonas": zones.duplicate(), "historia": story.duplicate(true), "pedazos": heart_pieces.duplicate(), "corazones_enteros": heart_whole.duplicate(), "trofeos": trophies.duplicate(), "habilidades": skills.duplicate(), "lecturas": lore.duplicate(), "v": PARTIDA_V}


static func empty_spent() -> Dictionary:
	var out: Dictionary = {}
	for k: String in STATS:
		out[k] = 0
	return out


## Si una partida guardada es de la versión de ahora (las de antes se descartan).
static func is_current(d: Dictionary) -> bool:
	return int(d.get("v", 1)) >= PARTIDA_V


## Si una partida guardada tiene personaje (la pantalla de título solo ofrece Continuar con una de la versión de ahora).
static func has_saved_hero(d: Dictionary) -> bool:
	return d.get("personaje", {}) is Dictionary and not (d.get("personaje", {}) as Dictionary).is_empty()


static func from_dict(d: Dictionary) -> void:
	# R3.7a: una partida de antes no se adapta: se empieza de cero (las opciones están en otra sección y quedan).
	if not is_current(d):
		discarded_old = has_saved_hero(d) or discarded_old
		new_game()
		return
	banked = maxi(0, int(d.get("oro", banked)))
	potions = clampi(int(d.get("pociones", potions)), 0, int(econ()["pociones_max"]))
	deepest = maxi(0, int(d.get("piso_max", deepest)))
	portal_floor = maxi(0, int(d.get("portal", portal_floor)))
	mats = _counts(d.get("materiales", mats))
	kills = _counts(d.get("muertes", kills))
	_load_items(d)
	level = maxi(1, int(d.get("nivel", level)))
	xp = clampi(int(d.get("xp", xp)), 0, xp_to_next() - 1)
	points = maxi(0, int(d.get("puntos", points)))
	var sp: Dictionary = _counts(d.get("repartidos", spent))
	spent = empty_spent()
	for k: String in STATS:
		spent[k] = mini(int(sp.get(k, 0)), stat_cap(k))
	hero = clean_hero(d.get("personaje", hero))
	hour = fposmod(float(d.get("hora", hour)), 24.0)
	day = maxi(1, int(d.get("dia", day)))
	secrets = (d.get("secretos", {}) as Dictionary).duplicate(true) if d.get("secretos", {}) is Dictionary else {}
	var pz: Dictionary = d.get("pesca", {}) if d.get("pesca", {}) is Dictionary else {}
	fish = _counts(pz.get("peces", {}))
	fish_records = _counts(pz.get("records", {}))
	rods = (pz.get("canas", []) as Array).duplicate() if pz.get("canas", []) is Array else []
	var mq: Dictionary = d.get("misiones", {}) if d.get("misiones", {}) is Dictionary else {}
	quests = (mq.get("estado", {}) as Dictionary).duplicate(true) if mq.get("estado", {}) is Dictionary else {}
	board = (mq.get("tablero", {}) as Dictionary).duplicate(true) if mq.get("tablero", {}) is Dictionary else {}
	cosmetics = (mq.get("cosmeticos", []) as Array).duplicate() if mq.get("cosmeticos", []) is Array else []
	dungeon = (d.get("mazmorra", {}) as Dictionary).duplicate(true) if d.get("mazmorra", {}) is Dictionary else {}
	claimed = (d.get("hitos", claimed) as Array).duplicate() if d.get("hitos", claimed) is Array else []
	incursion = (d.get("incursion", {}) as Dictionary).duplicate(true) if d.get("incursion", {}) is Dictionary else {}
	portal = (d.get("portal_abierto", {}) as Dictionary).duplicate(true) if d.get("portal_abierto", {}) is Dictionary else {}
	storage = clean_storage(d.get("guardado", {}))
	scrolls = clampi(int(d.get("pergaminos", scrolls)), 0, int(econ()["pergamino"]["max"]))
	bomb_bag = maxi(0, int(d.get("bolsa_bombas", 0)))
	bombs = clampi(int(d.get("bombas", 0)), 0, bomb_bag)
	zones = []
	var zl: Variant = d.get("zonas", [])
	if zl is Array:
		for z: Variant in zl:
			if not zones.has(int(z)):
				zones.append(int(z))
	story = Story.clean(d.get("historia"), deepest, not hero.is_empty())
	heart_pieces = _known_ids(d.get("pedazos", []), "pedazos")
	heart_whole = _known_ids(d.get("corazones_enteros", []), "enteros")
	trophies = (d.get("trofeos", []) as Array).duplicate() if d.get("trofeos", []) is Array else []
	lore = []
	var lrs: Variant = d.get("lecturas", [])
	if lrs is Array:
		for lr: Variant in lrs:
			if lr is String and not lore.has(lr) and not Lore.find(lr).is_empty():
				lore.append(lr)
	skills = []
	var sks: Variant = d.get("habilidades", [])
	if sks is Array:
		for sk: Variant in sks:
			if sk is String and not skills.has(sk) and Skills.ids().has(sk):
				skills.append(sk)


## Los ids de una lista guardada que existen en corazones.<kind>, sin repetir.
static func _known_ids(v: Variant, kind: String) -> Array:
	var out: Array = []
	if v is Array:
		for id: Variant in v:
			if (prog()["corazones"][kind] as Dictionary).has(str(id)) and not out.has(str(id)):
				out.append(str(id))
	return out


static func _counts(v: Variant) -> Dictionary:
	var out: Dictionary = {}
	if v is Dictionary:
		for k: Variant in v:
			out[str(k)] = maxi(0, int(v[k]))
	return out


# --- Materiales y anciano ---

## Material que suelta un enemigo ("" si no suelta nada esta vez).
static func material_drop(enemy_id: String) -> String:
	var b: Dictionary = prog()["botin"].get(enemy_id, {})
	# R3.7b: la Suerte multiplica la probabilidad (con su tope, data/atributos.json).
	if b.is_empty() or randf() >= float(b["prob"]) * (1.0 + Attributes.bonus("botin")):
		return ""
	return b["material"]


static func add_run_mat(id: String, n: int = 1) -> void:
	run_mats[id] = int(run_mats.get(id, 0)) + n


static func mat_count(id: String) -> int:
	return int(mats.get(id, 0))


static func mat_price(id: String) -> int:
	return int(prog()["materiales"][id]["precio"])


## Le vende a Rosa `n` de ese material (todos si n < 0). Devuelve el oro que dio.
static func sell_mat(id: String, n: int = -1) -> int:
	var k: int = mat_count(id) if n < 0 else mini(n, mat_count(id))
	var got: int = k * mat_price(id)
	mats[id] = mat_count(id) - k
	banked += got
	return got


static func add_kill(enemy_id: String) -> void:
	Quests.on_kill(enemy_id)
	kills[enemy_id] = int(kills.get(enemy_id, 0)) + 1


static func milestone_done(m: Dictionary) -> bool:
	if m.has("matar"):
		return int(kills.get(m["matar"], 0)) >= int(m["cantidad"])
	if m.has("piso"):
		return deepest >= int(m["piso"])
	if m.has("jefe"):
		return int(kills.get(m["jefe"], 0)) >= 1
	if m.has("traer"):
		for id: String in m["traer"]:
			if mat_count(id) < int(m["traer"][id]):
				return false
		return true
	return false


## Hitos cumplidos que el anciano todavía no pagó.
static func pending_milestones() -> Array:
	return (Quests.errands() as Array).filter(func(m: Dictionary) -> bool: return milestone_done(m) and not claimed.has(m["id"]))


## Cuánto lleva de un encargo y cuánto pide: [actual, meta].
static func milestone_progress(m: Dictionary) -> Vector2i:
	if m.has("matar"):
		return Vector2i(mini(int(kills.get(m["matar"], 0)), int(m["cantidad"])), int(m["cantidad"]))
	if m.has("piso"):
		return Vector2i(mini(deepest, int(m["piso"])), int(m["piso"]))
	if m.has("jefe"):
		return Vector2i(mini(int(kills.get(m["jefe"], 0)), 1), 1)
	var have: int = 0
	var need: int = 0
	for id: String in m.get("traer", {}):
		need += int(m["traer"][id])
		have += mini(mat_count(id), int(m["traer"][id]))
	return Vector2i(have, need)


## El encargo dicho por Don Elías: "Vencé a 10 murciélagos", "Llegá al piso 4", "Traeme 5 huesos".
static func milestone_text(m: Dictionary) -> String:
	var s: String = TranslationServer.translate(m["nombre"])
	if m.has("piso"):
		return s % int(m["piso"])
	if m.has("traer"):
		var id: String = (m["traer"] as Dictionary).keys()[0]
		return s % [int(m["traer"][id]), TranslationServer.translate(prog()["materiales"][id]["nombre"])]
	return s


## Encargos que se muestran: los que no se cobraron, los listos primero.
static func open_milestones() -> Array:
	var open: Array = (Quests.errands() as Array).filter(func(m: Dictionary) -> bool: return not claimed.has(m["id"]))
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return milestone_done(a) and not milestone_done(b))
	return open


## Entrega un encargo cumplido (los de traer se llevan los materiales) y cobra. Devuelve el oro (0 si no se pudo).
static func claim_milestone(id: String) -> int:
	for m: Dictionary in Quests.errands():
		if m["id"] == id and milestone_done(m) and not claimed.has(id):
			for mat: String in m.get("traer", {}):
				mats[mat] = mat_count(mat) - int(m["traer"][mat])
			claimed.append(id)
			banked += int(m["premio"])
			return int(m["premio"])
	return 0


## Cobra todos los hitos pendientes. Devuelve el oro.
static func claim_milestones() -> int:
	var got: int = 0
	for m: Dictionary in pending_milestones():
		got += claim_milestone(m["id"])
	return got

# --- Inventario y equipo ---

static func item_def(id: String) -> Dictionary:
	return prog()["objetos"].get(id, {})


## Suma un objeto (nivel 0) y devuelve su índice. Durante una incursión entra a la bolsa (en riesgo hasta volver).
static func add_item(id: String, bag: bool = false) -> int:
	var it: Dictionary = {"id": id, "nivel": 0}
	if bag:
		it["bolsa"] = true
	items.append(it)
	return items.size() - 1


static func is_bag_item(index: int) -> bool:
	return index >= 0 and index < items.size() and bool(items[index].get("bolsa", false))


## Saca los objetos para los que `drop` (índice → bool) da true y corrige lo puesto. Devuelve cuántos sacó.
static func remove_items(drop: Callable) -> int:
	var worn: Dictionary = {}
	for slot: String in equipped:
		var i: int = int(equipped[slot])
		worn[slot] = items[i] if i >= 0 and i < items.size() else null
	var kept: Array = []
	var n: int = 0
	for i: int in items.size():
		if drop.call(i):
			n += 1
		else:
			kept.append(items[i])
	items = kept
	for slot: String in worn:
		equipped[slot] = kept.find(worn[slot]) if worn[slot] != null else -1
	return n


## Pone el objeto `index` en su ranura (saca el que estaba).
static func equip(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	equipped[item_def(items[index]["id"])["ranura"]] = index


static func equipped_item(slot: String) -> Dictionary:
	var i: int = int(equipped.get(slot, -1))
	return items[i] if i >= 0 and i < items.size() else {}


static func is_equipped(index: int) -> bool:
	return equipped.values().has(index)


## Lo que da un objeto a su nivel: {"dano": n, "defensa": n}. R3.7a: la defensa de la coraza es en cuartos de
## corazón. R3.8a: la coraza no tiene niveles (sube solo de tier, con la forja): su defensa es la de su tier.
static func item_stats(item: Dictionary) -> Dictionary:
	var d: Dictionary = item_def(item["id"])
	var lv: int = int(item["nivel"])
	return {
		"dano": int(d.get("dano", 0)) + int(d.get("dano_por_nivel", 0)) * lv,
		"defensa": int(d.get("defensa", 0)),
	}


## R3.8a: si el objeto se afila con niveles (+1, +2…): las espadas sí, la coraza y los accesorios no.
static func has_levels(item: Dictionary) -> bool:
	return int(item_def(item["id"]).get("dano_por_nivel", 0)) > 0


## R3.8a: el daño de un tajo (el primero del combo) con esa espada, sin la Fuerza.
static func weapon_hit(item: Dictionary) -> int:
	var first: Dictionary = CombatData.player()["attack"]["steps"][0]
	return int(first["damage"]) + int(item_stats(item)["dano"])


## Lo que cambia en el jugador por el equipo y el nivel de cuenta. Todo en cero (y multiplicadores en 1) si no hay nada.
## R3.7a: "corazones" (los que tenés, más los de las bendiciones, con el tope) y "defensa" en cuartos.
static func player_stats() -> Dictionary:
	var st := {"corazones": max_hearts(), "dano": 0, "defensa": 0, "fuerza": 1.0, "velocidad": 1.0, "ataque": 1.0, "recarga_dash": 0.0, "critico": 0.0, "botin": 0.0, "dash": false, "nivel_arma": 0, "tinte_arma": "", "estela": "", "pocion_corazones": 0}
	for slot: String in ["arma", "armadura"]:
		var it: Dictionary = equipped_item(slot)
		if it.is_empty():
			continue
		var s: Dictionary = item_stats(it)
		st["dano"] += s["dano"]
		st["defensa"] += s["defensa"]
		if slot == "arma":
			st["nivel_arma"] = int(it["nivel"])
			st["tinte_arma"] = str(item_def(it["id"]).get("tinte", ""))
			st["estela"] = str(item_def(it["id"]).get("estela", ""))
	# El accesorio puesto (el Amuleto de Marta: un corazón más por poción).
	var acc: Dictionary = equipped_item("accesorio")
	if not acc.is_empty():
		var fx: Dictionary = item_def(acc["id"]).get("efecto", {})
		st["pocion_corazones"] += int(fx.get("pocion_corazones", 0))
	# Bendición del círculo de hongos: un corazón más durante la bajada.
	if str(secrets.get("bendicion", "")) == "activa":
		st["corazones"] += int(secrets_cfg()["bendicion"]["corazones"])
	# Bendiciones del altar (las de la incursión en curso): corazones y cuartos de defensa.
	st["corazones"] = mini(int(st["corazones"]) + int(Blessings.total("corazones")), Hearts.cap())
	st["defensa"] += int(Blessings.total("defensa"))
	# R3.7b: los atributos (data/atributos.json), con lo que sumen las bendiciones de daño y velocidad y su tope.
	st["fuerza"] = 1.0 + Attributes.bonus("dano")
	st["velocidad"] = 1.0 + Attributes.bonus("movimiento")
	st["ataque"] = 1.0 + Attributes.bonus("ataque")
	st["recarga_dash"] = Attributes.bonus("recarga_dash")
	st["critico"] = Attributes.bonus("critico")
	st["botin"] = Attributes.bonus("botin")
	# R3.7c: el dash, recién cuando se aprende.
	st["dash"] = has_skill("dash")
	return st


static func fish_cfg() -> Dictionary:
	if _fish_cfg.is_empty():
		_fish_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/pesca.json"))
	return _fish_cfg


## El nombre del pez en el idioma del juego (clave FISH_<ID> de i18n/textos.csv).
static func fish_name(id: String) -> String:
	return TranslationServer.translate("FISH_%s" % id.to_upper())


static func fish_def(id: String) -> Dictionary:
	for f: Dictionary in fish_cfg()["peces"]:
		if f["id"] == id:
			return f
	return {}


## La mejor caña que tenés ("" si ninguna): la de la isla, la de Ramiro o la de bambú.
static func best_rod() -> String:
	for r: String in ["isla", "ramiro", "bambu"]:
		if rods.has(r):
			return r
	return ""


## Suma un pez pescado. Devuelve si es la primera vez que sale ese pez.
static func add_fish(id: String, cm: int) -> bool:
	secrets["peces_pescados"] = int(secrets.get("peces_pescados", 0)) + 1
	Quests.on_fish(id)
	var first: bool = not fish_records.has(id)
	fish[id] = int(fish.get(id, 0)) + 1
	fish_records[id] = maxi(int(fish_records.get(id, 0)), cm)
	return first


static func fish_count() -> int:
	var n: int = 0
	for k: String in fish:
		n += int(fish[k])
	return n


## Saca un pez (el más barato) para el gato. Devuelve si había alguno.
static func take_cheapest_fish() -> bool:
	var best: String = ""
	var price: int = 1 << 30
	for k: String in fish:
		if int(fish[k]) > 0 and int(fish_def(k).get("precio", 0)) < price:
			best = k
			price = int(fish_def(k).get("precio", 0))
	if best == "":
		return false
	fish[best] = int(fish[best]) - 1
	return true


## Vende todos los pescados a Ramiro. Devuelve el oro.
static func sell_all_fish() -> int:
	var gold: int = 0
	for k: String in fish:
		gold += int(fish[k]) * int(fish_def(k).get("precio", 0))
	fish = {}
	banked += gold
	return gold


static func secrets_cfg() -> Dictionary:
	if _secrets_cfg.is_empty():
		_secrets_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/secretos.json"))
	return _secrets_cfg


## La bendición se activa al bajar a la mazmorra y se termina al volver a la superficie.
static func blessing_on_floor(floor_n: int) -> void:
	var b: String = str(secrets.get("bendicion", ""))
	if floor_n > 0 and b == "lista":
		secrets["bendicion"] = "activa"
	elif floor_n == 0 and b == "activa":
		secrets.erase("bendicion")


static func _load_items(d: Dictionary) -> bool:
	var raw: Variant = d.get("objetos", null)
	if not raw is Array:
		return false
	var loaded: Array = []
	for it: Variant in raw:
		if it is Dictionary and not item_def(str(it.get("id", ""))).is_empty():
			var one: Dictionary = {"id": str(it["id"]), "nivel": clampi(int(it.get("nivel", 0)), 0, 99)}
			if bool(it.get("bolsa", false)):
				one["bolsa"] = true
			loaded.append(one)
	if loaded.is_empty():
		return false
	items = loaded
	equipped = {"arma": -1, "armadura": -1, "accesorio": -1}
	var eq: Variant = d.get("puesto", {})
	if eq is Dictionary:
		for slot: String in SLOTS:
			var i: int = int(eq.get(slot, -1))
			if i >= 0 and i < items.size() and item_def(items[i]["id"])["ranura"] == slot:
				equipped[slot] = i
	return true

# --- R3.1: tiers, forja, corazones y trofeos ---

## R3.7a: los corazones que tenés (sin bendiciones): los de empezar, uno por cada cuatro pedazos y los enteros, con
## el tope de data/progresion.json.
static func max_hearts() -> int:
	return mini(Hearts.start() + heart_pieces.size() / Hearts.pieces_per_heart() + heart_whole.size(), Hearts.cap())


## Pedazos que van hacia el próximo corazón (0..3).
static func pieces_toward_next() -> int:
	return heart_pieces.size() % Hearts.pieces_per_heart()


## Suma el pedazo `id`. 0: ya lo tenías (o no existe), nada cambia; 1: un pedazo más; 2: completó un corazón.
static func add_heart_piece(id: String) -> int:
	if heart_pieces.has(id) or not (prog()["corazones"]["pedazos"] as Dictionary).has(id):
		return 0
	heart_pieces.append(id)
	return 2 if pieces_toward_next() == 0 else 1


## Suma el corazón entero `id` (el del Rey). false si ya lo tenías o no existe.
static func add_whole_heart(id: String) -> bool:
	if heart_whole.has(id) or not (prog()["corazones"]["enteros"] as Dictionary).has(id):
		return false
	heart_whole.append(id)
	return true


## Pedazos de una zona: [los que tenés, los que hay].
static func zone_pieces(zone: int) -> Vector2i:
	var have: int = 0
	var total: int = 0
	var all: Dictionary = prog()["corazones"]["pedazos"]
	for id: String in all:
		if int(all[id].get("zona", 0)) == zone:
			total += 1
			if heart_pieces.has(id):
				have += 1
	return Vector2i(have, total)


static func add_trophy(id: String) -> void:
	if not trophies.has(id):
		trophies.append(id)


## Índice del objeto de esa línea ("espada" o "coraza") en el inventario: hay uno solo. -1 si no hay.
static func line_index(line: String) -> int:
	for i: int in items.size():
		if str(item_def(items[i]["id"]).get("linea", "")) == line:
			return i
	return -1


static func line_tier(line: String) -> int:
	var i: int = line_index(line)
	return int(item_def(items[i]["id"]).get("tier", 0)) if i >= 0 else 0


## Pasa la espada o la coraza al objeto de otro tier: es la misma pieza (conserva las mejoras de Bruno y queda puesta).
static func set_tier(id: String) -> void:
	var def: Dictionary = item_def(id)
	var i: int = line_index(str(def.get("linea", "")))
	if i < 0:
		i = add_item(id)
	else:
		items[i]["id"] = id
		items[i].erase("bolsa")
	equip(i)


## Lo que pide la forja del próximo tier de la coraza ({} si no hay otro). {"objeto", "oro", "materiales"}.
static func forge_next() -> Dictionary:
	var list: Array = prog()["forja"]["coraza"]
	var t: int = line_tier("coraza")
	return list[t] if t < list.size() else {}


## Si la forja se muestra: hay otro tier y ya tenés su material de élite.
static func forge_shown() -> bool:
	var f: Dictionary = forge_next()
	if f.is_empty():
		return false
	for id: String in f["materiales"]:
		if bool(prog()["materiales"][id].get("elite", false)) and mat_count(id) > 0:
			return true
	return false


static func can_forge() -> bool:
	var f: Dictionary = forge_next()
	if f.is_empty() or banked < int(f["oro"]):
		return false
	for id: String in f["materiales"]:
		if mat_count(id) < int(f["materiales"][id]):
			return false
	return true


## Paga y forja el próximo tier de la coraza.
static func forge() -> bool:
	if not can_forge():
		return false
	var f: Dictionary = forge_next()
	banked -= int(f["oro"])
	for id: String in f["materiales"]:
		mats[id] = mat_count(id) - int(f["materiales"][id])
	set_tier(str(f["objeto"]))
	return true


# --- Herrería ---

## Lo que cuesta subir un nivel lo puesto en esa ranura ({} si ya está al máximo o no hay nada).
static func upgrade_cost(slot: String) -> Dictionary:
	var it: Dictionary = equipped_item(slot)
	var costs: Array = prog()["herreria"].get(slot, [])
	# R3.8a: nada se cobra sin dar algo: solo lo que sube con el nivel (la espada) tiene mejoras.
	if it.is_empty() or not has_levels(it) or upgrade_gain(slot) <= 0:
		return {}
	# La mejora +6 se habilita con la misión del fuelle de Bruno.
	if int(it["nivel"]) == costs.size() and int(secrets.get("herreria_max", costs.size())) > costs.size() and (prog()["herreria"]["sexto"] as Dictionary).has(slot):
		return prog()["herreria"]["sexto"][slot]
	if int(it["nivel"]) >= costs.size():
		return {}
	return costs[int(it["nivel"])]


## R3.8a: cuánto suma la próxima mejora de esa ranura (daño de un tajo). 0 si no suma nada.
static func upgrade_gain(slot: String) -> int:
	var it: Dictionary = equipped_item(slot)
	if it.is_empty():
		return 0
	var next: Dictionary = it.duplicate()
	next["nivel"] = int(it["nivel"]) + 1
	return int(item_stats(next)["dano"]) - int(item_stats(it)["dano"])


## Qué falta para pagar esa mejora: {"oro": n, "materiales": {id: n}} (vacío si alcanza).
static func upgrade_missing(slot: String) -> Dictionary:
	var cost: Dictionary = upgrade_cost(slot)
	var out: Dictionary = {}
	if cost.is_empty():
		return out
	if banked < int(cost["oro"]):
		out["oro"] = int(cost["oro"]) - banked
	var m: Dictionary = {}
	for id: String in cost.get("materiales", {}):
		var need: int = int(cost["materiales"][id]) - mat_count(id)
		if need > 0:
			m[id] = need
	if not m.is_empty():
		out["materiales"] = m
	return out


static func can_upgrade(slot: String) -> bool:
	return not upgrade_cost(slot).is_empty() and upgrade_missing(slot).is_empty()


## Paga y sube un nivel lo puesto en esa ranura.
static func upgrade(slot: String) -> bool:
	if not can_upgrade(slot):
		return false
	var cost: Dictionary = upgrade_cost(slot)
	banked -= int(cost["oro"])
	for id: String in cost.get("materiales", {}):
		mats[id] = mat_count(id) - int(cost["materiales"][id])
	equipped_item(slot)["nivel"] = int(equipped_item(slot)["nivel"]) + 1
	return true

# --- Nivel de cuenta ---

## Experiencia que da un enemigo en un piso.
static func xp_for(enemy_id: String, floor_n: int) -> int:
	var x: Dictionary = prog()["experiencia"]
	var base: int = int(x["por_enemigo"].get(enemy_id, 0))
	return roundi(base * (1.0 + float(x["extra_por_piso"]) * maxi(0, floor_n - 1)))


static func xp_to_next() -> int:
	var x: Dictionary = prog()["experiencia"]
	return roundi(float(x["base"]) * pow(float(x["factor"]), level - 1))


## Suma experiencia; devuelve cuántos niveles se subieron (cada uno da puntos).
static func add_xp(n: int) -> int:
	var ups: int = 0
	xp += n
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		points += int(prog()["experiencia"]["puntos_por_nivel"])
		ups += 1
	return ups


static func stat_cap(_stat: String) -> int:
	return Attributes.max_points()


static func can_spend(stat: String) -> bool:
	return points > 0 and STATS.has(stat) and int(spent.get(stat, 0)) < stat_cap(stat)


## R3.7b: ¿sabe esta habilidad? (el dash se aprende en el juego; data/habilidades.json).
static func has_skill(id: String) -> bool:
	return skills.has(id)


## Aprende una habilidad; devuelve false si ya la sabía.
static func learn_skill(id: String) -> bool:
	if skills.has(id):
		return false
	skills.append(id)
	return true


## Pone un punto en un atributo (STATS).
static func spend(stat: String) -> bool:
	if not can_spend(stat):
		return false
	points -= 1
	spent[stat] = int(spent[stat]) + 1
	return true

# --- Personaje ---

const NAME_MAX: int = 12


static func has_hero() -> bool:
	return not hero.is_empty()


## Cuerpo del protagonista ("chico" o "chica"; "chico" si todavía no se creó).
static func hero_body() -> String:
	return str(hero.get("cuerpo", "chico"))


## Colores por grupo (piel, pelo, ropa) para CharacterVisual.apply_look.
static func hero_look() -> Dictionary:
	var out: Dictionary = (CharacterVisual.appearance()["por_defecto"][hero_body()] as Dictionary).duplicate()
	for g: String in out:
		if hero.has(g):
			out[g] = hero[g]
	return out


static func hero_name() -> String:
	return str(hero.get("nombre", ""))


## El nombre para mostrar: el elegido, o "Aventurero" / "Aventurera" si todavía no hay.
static func display_name() -> String:
	var n: String = hero_name()
	if n != "":
		return n
	return TranslationServer.translate("NAME_DEFAULT_BOY" if hero_body() == "chico" else "NAME_DEFAULT_GIRL")


## Guarda el personaje elegido, corrigiendo lo que no sea válido.
static func set_hero(body: String, name_: String, look: Dictionary) -> void:
	var d: Dictionary = look.duplicate()
	d["cuerpo"] = body
	d["nombre"] = name_
	hero = clean_hero(d)


## Un personaje válido o {} si no lo es: cuerpo conocido, nombre recortado y colores que existen (si no, los de
## por defecto de ese cuerpo).
static func clean_hero(v: Variant) -> Dictionary:
	if not v is Dictionary:
		return {}
	var a: Dictionary = CharacterVisual.appearance()
	var body: String = str(v.get("cuerpo", ""))
	if not (a["cuerpos"] as Array).has(body):
		return {}
	var out: Dictionary = {"cuerpo": body, "nombre": clean_name(str(v.get("nombre", "")))}
	for g: String in a["grupos"]:
		var c: String = str(v.get(g, ""))
		var ok: bool = (a["grupos"][g]["colores"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == c)
		out[g] = c if ok else str(a["por_defecto"][body][g])
	return out


## Sin saltos de línea ni caracteres de control, sin espacios de más y con NAME_MAX letras como mucho.
static func clean_name(s: String) -> String:
	var out: String = ""
	for ch: String in s:
		var code: int = ch.unicode_at(0)
		out += " " if code < 32 or code == 127 else ch
	var words: PackedStringArray = out.split(" ", false)
	return " ".join(words).substr(0, NAME_MAX).strip_edges()


## De noche: de las 20 a las 6.
static func is_night(h: float) -> bool:
	return h >= 20.0 or h < 6.0

# --- Cofre de guardado ---

static func empty_storage() -> Dictionary:
	return {"oro": 0, "materiales": {}, "objetos": [], "pociones": 0, "pergaminos": 0}


## Un cofre válido desde lo guardado (lo que no se entiende se descarta).
static func clean_storage(v: Variant) -> Dictionary:
	var out: Dictionary = empty_storage()
	if not v is Dictionary:
		return out
	out["oro"] = maxi(0, int(v.get("oro", 0)))
	out["materiales"] = _counts(v.get("materiales", {}))
	out["pociones"] = maxi(0, int(v.get("pociones", 0)))
	out["pergaminos"] = maxi(0, int(v.get("pergaminos", 0)))
	var list: Variant = v.get("objetos", [])
	if list is Array:
		for it: Variant in list:
			if it is Dictionary and not item_def(str(it.get("id", ""))).is_empty():
				(out["objetos"] as Array).append({"id": str(it["id"]), "nivel": clampi(int(it.get("nivel", 0)), 0, 99)})
	return out
