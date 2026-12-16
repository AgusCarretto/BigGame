extends "res://tests/test_base.gd"
## v0.3: inventario y equipo. Arranca con espada y jubón puestos; equipar cambia lo que pega el jugador; la armadura
## baja el daño que recibe; la pantalla de inventario lista todo y equipa al tocar; se guarda.


func _initialize() -> void:
	_section("equipo inicial")
	Progress.new_game()
	_check_eq(Progress.items.size(), 2, "espada y jubón")
	_check_eq(Progress.equipped_item("arma").get("id", ""), "espada_corta", "la espada puesta")
	_check_eq(Progress.equipped_item("armadura").get("id", ""), "jubon", "el jubón puesto")
	var base: Dictionary = Progress.player_stats()
	_check(base["dano"] == 0 and base["defensa"] == 0, "sin mejoras no suma nada (el balance de v0.2 queda igual)")

	_section("objetos y niveles")
	var osea: int = Progress.add_item("espada_osea")
	Progress.equip(osea)
	_check_eq(Progress.equipped_item("arma").get("id", ""), "espada_osea", "equipar cambia el arma")
	_check(Progress.is_equipped(osea) and not Progress.is_equipped(0), "la anterior queda en la bolsa")
	var d: Dictionary = Progress.item_def("espada_osea")
	_check_eq(Progress.player_stats()["dano"], int(d["dano"]), "suma el daño del arma")
	Progress.items[1]["nivel"] = 3
	_check_eq(Progress.player_stats()["defensa"], 0, "R3.8a: la coraza no tiene niveles (un nivel viejo no suma)")
	_check(not InventoryPanel.item_title(Progress.items[1]).ends_with("+3"), "ni lo muestra en el nombre")
	Progress.items[1]["nivel"] = 0
	Progress.set_tier("cota_hueso")
	_check_eq(Progress.player_stats()["defensa"], 1, "la Cota de Hueso resta un cuarto de corazón (R3.7a)")
	Progress.items[0]["nivel"] = 2
	_check(InventoryPanel.item_title(Progress.items[0]).ends_with("+2"), "el nombre de la espada dice el nivel")

	_section("en el juego")
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	Progress.new_game()
	Progress.add_item("espada_osea")
	Progress.set_tier("cota_hueso")
	main.player.refresh_stats()
	var p: Player = main.player
	var hp: int = p.get_health().hp
	p.take_hit(15, p.global_position + Vector2.LEFT)
	_check_eq(p.get_health().hp, hp - Hearts.QUARTER * 2, "la armadura baja el golpe un cuarto (de 3 a 2)")
	p.take_hit(1, p.global_position + Vector2.LEFT)
	main.inventory.open()
	_check(main.inventory.is_open() and paused, "el inventario abre y pausa")
	_check_eq(main.game_menu.get_node("MenuButton").visible, false, "el botón Menú se esconde mientras está abierto")
	main.inventory.pick(2)
	_check_eq(int(p.stats["dano"]), int(Progress.item_def("espada_osea")["dano"]), "tocar la espada ósea la equipa y el jugador pega más")
	main.inventory.close()
	_check(not paused, "al cerrar sigue el juego")

	_section("guardado")
	var saved: Dictionary = Progress.to_dict()
	Progress.new_game()
	Progress.from_dict(saved)
	_check_eq(Progress.items.size(), 3, "los objetos vuelven")
	_check_eq(Progress.equipped_item("arma").get("id", ""), "espada_osea", "y lo que tenías puesto")
	_check_eq(str(Progress.items[1]["id"]), "cota_hueso", "con su tier")
	Progress.from_dict({"v": Progress.PARTIDA_V, "objetos": [{"id": "no_existe"}], "puesto": {"arma": 9}})
	_check_eq(Progress.items.size(), 3, "objetos rotos no pisan la partida")
	main.queue_free()
	await process_frame
	_finish()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
