extends SceneTree
## R3.7c: simulación de la dificultad con daño real (docs/decisiones-r3.7.md). No toca la partida guardada.
##   godot --headless --path . --script res://tools/simular_dificultad.gd [-- salida.md]
## Por piso (y el Rey), con el equipo esperado de data/dificultad.json puesto de verdad en Progress: un jugador real
## recibe cada golpe de cada enemigo (Player.take_hit, con los números del piso de Difficulty.scaled) hasta caer, con
## y sin la coraza esperada; y le pega con su daño real (Player.strike_damage_for, el combo en orden) hasta vencerlo.
## Imprime una tabla en Markdown por piso (y la guarda si se pasa un archivo).

const ARMOR_BY_DEF: Dictionary = {0: "jubon", 1: "cota_hueso", 2: "coraza_honda"}

var out: PackedStringArray = []
var room: Room
var player: Player


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	room = load("res://game/room/room.tscn").instantiate()
	root.add_child(room)
	await process_frame
	_line("Simulación con daño real (`tools/simular_dificultad.gd`). \"Cae con\": golpes de ese ataque que hacen falta")
	_line("para tumbar al jugador con la vida llena (el rango va del golpe más fuerte al más débil del enemigo). \"Para")
	_line("vencerlo\": tajos del combo en orden (el segundo pega dos veces), sin críticos.")
	_line("")
	for n: int in range(1, 6):
		await _floor(n, false)
	await _floor(5, true)
	print("\n".join(out))
	if args.size() > 0:
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string("\n".join(out) + "\n")
	quit()


func _floor(n: int, boss: bool) -> void:
	var eq: Dictionary = Difficulty.gear(n, boss)
	var ids: Array = Difficulty.floor_cfg(n).get("enemigos", [])
	if boss:
		ids = ["rey"]
	else:
		ids = ids.filter(func(id: String) -> bool: return Difficulty.enemy_class(id) != "jefe")
	await _gear(eq, true)
	var hearts: int = int(player.stats["corazones"])
	_line("#### %s" % ("El Rey (piso 5, equipo del jefe)" if boss else "Piso %d" % n))
	_line("")
	var def_q: int = int(eq["defensa"])
	var str_p: int = int(eq.get("fuerza", 0))
	_line("Equipo: espada tier %d +%d, coraza %s (%s), %d corazones, %s de Fuerza; daño del tajo %s." % [
		int(eq["espada"]), int(eq["mejora"]), _armor_name(def_q), ("−%s por golpe" % Hearts.text(def_q * Hearts.QUARTER)) if def_q > 0 else "no resta",
		hearts, "1 punto" if str_p == 1 else "%d puntos" % str_p, _combo_text()])
	_line("")
	_line("| Enemigo | Golpe más fuerte | Cae con (coraza) | Cae con (sin coraza) | Para vencerlo |")
	_line("|---|---|---|---|---|")
	for id: String in ids:
		var cfg: Dictionary = Difficulty.scaled(CombatData.enemy(id), id, n)
		var with_armor: Vector2i = await _hits_to_fall(cfg, eq, true)
		var top: int = _strongest(cfg)
		var bare: Vector2i = await _hits_to_fall(cfg, eq, false)
		await _gear(eq, true)
		_line("| %s | %s | %s | %s | %d |" % [tr(_enemy_name(id)), Hearts.text(Hearts.damage(top, int(player.stats["defensa"]))), _range(with_armor), _range(bare), _hits_to_kill(int(cfg["max_hp"]))])
	_line("")


## Pone el equipo esperado de verdad (espada, coraza, corazones y Fuerza) y arma un jugador nuevo con esas stats.
func _gear(eq: Dictionary, armor: bool) -> void:
	Progress.new_game()
	var sword: String = ""
	for id: String in Progress.prog()["objetos"]:
		var d: Dictionary = Progress.prog()["objetos"][id]
		if str(d.get("linea", "")) == "espada" and int(d.get("tier", -1)) == int(eq["espada"]):
			sword = id
	var coat: String = ARMOR_BY_DEF[int(eq["defensa"]) if armor else 0]
	Progress.items = [{"id": sword, "nivel": int(eq["mejora"])}, {"id": coat, "nivel": 0}]
	Progress.equipped = {"arma": 0, "armadura": 1, "accesorio": -1}
	for i: int in (int(eq["corazones"]) - Hearts.start()) * Hearts.pieces_per_heart():
		Progress.heart_pieces.append("sim_%d" % i)
	Progress.spent["fuerza"] = int(eq.get("fuerza", 0))
	if is_instance_valid(player):
		player.queue_free()
		await process_frame
	player = load("res://game/player/player.tscn").instantiate()
	room.add_child(player)
	player.global_position = room.player_spawn()
	await process_frame
	player.refresh_stats()


## Golpes de cada ataque del enemigo hasta caer: (el más fuerte, el más débil). Un jugador nuevo por ataque (al
## caer queda muerto) y sin la invulnerabilidad del golpe entre uno y otro.
func _hits_to_fall(cfg: Dictionary, eq: Dictionary, armor: bool) -> Vector2i:
	var best: int = 9999
	var worst: int = 0
	for k: String in _damage_keys(cfg):
		await _gear(eq, armor)
		var h: Health = player.get_health()
		var n: int = 0
		while not h.is_dead() and n < 200:
			h.tick(99.0)
			player.take_hit(int(cfg[k]), player.global_position + Vector2.LEFT * 8.0)
			n += 1
		best = mini(best, n)
		worst = maxi(worst, n)
	return Vector2i(best, worst)


func _strongest(cfg: Dictionary) -> int:
	var top: int = 0
	for k: String in _damage_keys(cfg):
		top = maxi(top, int(cfg[k]))
	return top


func _damage_keys(cfg: Dictionary) -> Array[String]:
	var out_k: Array[String] = []
	for k: String in cfg:
		if (k == "damage" or (k.ends_with("_dano") and not k in Difficulty.NOT_DAMAGE)) and (cfg[k] is float or cfg[k] is int) and float(cfg[k]) > 0.0:
			out_k.append(k)
	return out_k


## Tajos para vencerlo: el combo en orden (cada ventana activa es un golpe), con el daño real del jugador.
func _hits_to_kill(hp: int) -> int:
	var steps: Array = CombatData.player()["attack"]["steps"]
	var left: float = hp
	var n: int = 0
	# R3.8a: con la fracción de la Fuerza, como Player.deal_damage (en promedio, exacto).
	while left > 0.0001 and n < 999:
		for st: Dictionary in steps:
			for w: Variant in st["active"]:
				if left <= 0.0001:
					break
				left -= player.strike_damage_raw(st, false)
				n += 1
	return n


func _combo_text() -> String:
	var parts: PackedStringArray = []
	for st: Dictionary in CombatData.player()["attack"]["steps"]:
		parts.append(str(player.strike_damage_for(st, false)))
	return " / ".join(parts)


func _range(v: Vector2i) -> String:
	return str(v.x) if v.x == v.y else "%d a %d" % [v.x, v.y]


func _armor_name(def_q: int) -> String:
	return tr(str(Progress.item_def(ARMOR_BY_DEF[def_q])["nombre"]))


func _enemy_name(id: String) -> String:
	var names: Dictionary = {"skeleton": "Esqueleto", "bat": "Murciélago", "slime": "Baba", "babita": "Babita", "capitan": "Capitán Esqueleto", "reina": "Baba Reina", "gusano": "Gusano", "gusano_grande": "Gusano de Roca", "arquero": "Esqueleto arquero", "gemelo": "Capitán gemelo (cada uno)", "caballero": "Caballero del Juramento", "rey": "Rey Esqueleto"}
	return names.get(id, id)


func _line(s: String) -> void:
	out.append(s)
