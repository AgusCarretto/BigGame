extends "res://tests/test_base.gd"
## Pantallas de la aldea: la tienda (comprar y vender, con confirmación), la herrería (antes y después, lo que
## falta en rojo, Mejorar), los encargos de Don Elías (los de traer se llevan los materiales; los cumplidos
## primero) y la pantalla de personaje (grilla, detalle con Equipar, pestaña de puntos).


func _initialize() -> void:
	var main: Main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await _real(0.3)
	Progress.new_game()
	Progress.banked = 100
	Progress.mats = {"hueso": 7, "ala": 3, "gelatina": 0}

	_section("tienda: comprar")
	var shop: ShopPanel = main.shop
	shop.open()
	_check(shop.is_open() and paused, "abre y pausa")
	_check_eq(shop.current_tab(), "comprar", "empieza en Comprar")
	var buy: Button = shop.find_child("BuyButton", true, false)
	buy.pressed.emit()
	_check(shop.confirm_visible(), "comprar pregunta antes")
	_check(shop.confirm_text().contains(str(Progress.potion_price())), "con el precio")
	var potions: int = Progress.potions
	shop.answer(false)
	_check_eq(Progress.potions, potions, "decir que no no compra")
	buy = shop.find_child("BuyButton", true, false)
	buy.pressed.emit()
	shop.answer(true)
	_check_eq(Progress.potions, potions + 1, "decir que sí compra una poción")
	_check_eq(Progress.banked, 100 - Progress.potion_price(), "y la cobra")

	_section("tienda: vender")
	shop.show_tab("vender")
	var gold: int = Progress.banked
	_check_eq(shop.sell("ala", 1), Progress.mat_price("ala"), "vender una ala paga su precio")
	_check_eq(Progress.mat_count("ala"), 2, "y se la lleva")
	shop.sell("ala")
	_check_eq(Progress.mat_count("ala"), 0, "vender todo deja en cero")
	_check_eq(Progress.banked, gold + 3 * Progress.mat_price("ala"), "y paga todo")
	shop.close()
	_check(not paused, "cerrar sigue el juego")

	_section("herrería")
	var smith: SmithPanel = main.smith
	Progress.banked = 0
	Progress.mats = {}
	smith.open()
	smith.select("arma")
	var up: Button = smith.find_child("UpgradeButton", true, false)
	_check(up.disabled, "sin oro ni huesos, Mejorar está apagado")
	var count: Label = smith.find_child("Cost_ala", true, false).find_child("Count", true, false)
	_check(count.text == "0/2" and count.get_theme_color("font_color") == UiKit.BAD, "lo que falta: tenés/necesitás en rojo (R3.8a)")
	_check(_has_text(smith, "→") and smith.change_text() != "", "muestra el antes y el después y qué cambia")
	Progress.banked = 500
	Progress.mats = {"hueso": 20, "ala": 20, "gelatina": 20}
	smith.select("arma")
	count = smith.find_child("Cost_ala", true, false).find_child("Count", true, false)
	_check(not up.disabled and count.get_theme_color("font_color") != UiKit.BAD, "con todo, se prende y nada queda en rojo")
	_check(smith.upgrade(), "Mejorar sube el arma")
	_check_eq(int(Progress.equipped_item("arma")["nivel"]), 1, "a +1")
	smith.close()

	_section("encargos")
	var elder: ElderPanel = main.elder
	Progress.mats = {"hueso": 5}
	elder.open()
	_check_eq(elder.shown()[0], "traer_huesos", "el encargo cumplido va primero")
	gold = Progress.banked
	_check(elder.claim("traer_huesos") > 0, "se entrega")
	_check_eq(Progress.mat_count("hueso"), 0, "y se lleva los huesos")
	_check(Progress.banked > gold, "y paga")
	_check(not elder.shown().has("traer_huesos"), "y deja de aparecer")
	_check_eq(elder.claim("murcielagos"), 0, "uno sin cumplir no se cobra")
	elder.close()

	_section("personaje")
	var inv: InventoryPanel = main.inventory
	var bone_sword: int = Progress.add_item("espada_osea")
	Progress.mats = {"gelatina": 4}
	Progress.points = 2
	inv.open()
	_check_eq(inv.current_tab(), "bolsa", "abre en la Bolsa (R3.9a)")
	var kinds: Array = inv.cells().map(func(c: Dictionary) -> String: return c["tipo"])
	_check(kinds.count("objeto") == Progress.items.size() and kinds.has("material") and kinds.has("pocion"), "la grilla tiene objetos, materiales y pociones (%s)" % [kinds])
	var at: int = inv.cells().find({"tipo": "objeto", "indice": bone_sword})
	inv.tap(at)
	_check(inv.detail_visible(), "tocar una casilla muestra el detalle")
	var eq: Button = inv.find_child("EquipButton", true, false)
	_check(eq != null, "con Equipar")
	eq.pressed.emit()
	_check(Progress.is_equipped(bone_sword), "y equipa")
	inv.show_tab("puntos")
	_check(not inv.is_open() and main.character.is_open(), "\"puntos\" lleva a la pantalla de personaje")
	main.character.stats.preview("fuerza")
	_check_eq(int(Progress.spent["fuerza"]), 0, "R3.7b: + muestra qué cambia, sin gastar")
	main.character.spend("fuerza")
	_check_eq(int(Progress.spent["fuerza"]), 1, "mantenerlo reparte un punto")
	_check_eq(Progress.points, 1, "y queda uno")
	main.character.close()

	main.queue_free()
	await _real(0.1)
	_finish()


func _has_text(node: Node, s: String) -> bool:
	for l: Node in node.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.contains(s):
			return true
	return false


func _real(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
