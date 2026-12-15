extends "res://tests/test_base.gd"
## Los datos de combate cargan y se validan (clave faltante o número negativo = inválido).


func _initialize() -> void:
	_section("archivos reales")
	var combat: Dictionary = CombatData.load_file(CombatData.COMBAT_PATH, CombatData.COMBAT_SCHEMA)
	_check(not combat.is_empty(), "combat.json válido")
	var enemies: Dictionary = CombatData.load_file(CombatData.ENEMIES_PATH, CombatData.ENEMY_SCHEMA)
	_check(not enemies.is_empty(), "enemies.json válido")
	_check(CombatData.player()["dodge"]["invuln"] > 0.0, "el esquive tiene invulnerabilidad")
	_check(CombatData.player()["attack"]["steps"].size() == 3, "tres golpes en la cadena")
	_check(CombatData.enemy("skeleton")["max_hp"] > 0, "esqueleto con vida")

	_section("inválidos")
	var missing: Dictionary = CombatData.player().duplicate(true)
	missing["dodge"].erase("cooldown")
	_check(CombatData.validate(missing, CombatData.COMBAT_SCHEMA).is_empty() == false, "falta dodge.cooldown → error")
	var negative: Dictionary = CombatData.player().duplicate(true)
	negative["potion"]["corazones"] = -5
	_check(not CombatData.validate(negative, CombatData.COMBAT_SCHEMA).is_empty(), "poción negativa → error")
	var bad_list: Dictionary = CombatData.player().duplicate(true)
	bad_list["attack"]["steps"][0]["active"] = [[4, 2]]
	_check(not CombatData.validate(bad_list, CombatData.COMBAT_SCHEMA).is_empty(), "cuadros activos al revés → error")
	_check(CombatData.validate(CombatData.player(), CombatData.COMBAT_SCHEMA).is_empty(), "el real no tiene errores")
	_finish()
