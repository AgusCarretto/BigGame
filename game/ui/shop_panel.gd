class_name ShopPanel
extends CanvasLayer
## La tienda de Rosa, en dos pestañas:
## - Comprar: la poción y el pergamino de regreso (este solo en la tienda), cuánto cura o qué hace, cuántos llevás y
##   su precio, con un botón grande y confirmación;
## - Vender: cada material que trajiste de la mazmorra con su ícono, cuántos tenés y lo que paga Rosa por cada
##   uno; se vende de a uno o todos, con confirmación.
## Pausa el juego mientras está abierta.

signal bought
signal sold(gold: int)
signal closed

const POTION: Texture2D = preload("res://assets/propio/pocion.png")
const SCROLL: Texture2D = preload("res://assets/propio/pergamino.png")

var _dim: ColorRect
var _tabs: Dictionary = {}
var _gold: Label
var _body: VBoxContainer
var _confirm: Control
var _confirm_text: Label
var _pending: Callable
var _tab: String = "comprar"


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parts: Array = UiKit.screen(self)
	_dim = parts[0]
	var panel: Panel = parts[1]
	var col := VBoxContainer.new()
	col.position = Vector2(14, 10)
	col.size = UiKit.SCREEN.size - Vector2(28, 20)
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UiText.label(tr("PLACE_SHOP"), UiText.SIZE, UiKit.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.coin())
	_gold = UiText.label("", UiText.SIZE, UiKit.GOLD)
	head.add_child(_gold)
	var close_b := UiKit.button(tr("MENU_CLOSE"), Vector2(96, 32))
	close_b.pressed.connect(close)
	head.add_child(close_b)
	col.add_child(head)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id: String in ["comprar", "vender"]:
		var t := UiKit.tab(tr("SHOP_TAB_BUY") if id == "comprar" else tr("SHOP_TAB_SELL"))
		t.button_group = group
		t.pressed.connect(show_tab.bind(id))
		tabs.add_child(t)
		_tabs[id] = t
	col.add_child(tabs)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)
	_build_confirm(panel)
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


## `potions_only`: Rosa fuera de su tienda (en la posada) solo vende pociones, sin la pestaña Vender.
func open(tab: String = "comprar", potions_only: bool = false) -> void:
	(_tabs["vender"] as Button).visible = not potions_only
	_dim.visible = true
	get_tree().paused = true
	show_tab("comprar" if potions_only else tab)


func can_sell() -> bool:
	return (_tabs["vender"] as Button).visible


func close() -> void:
	if not _dim.visible:
		return
	_dim.visible = false
	_confirm.visible = false
	get_tree().paused = false
	closed.emit()


func show_tab(tab: String) -> void:
	_tab = tab
	for id: String in _tabs:
		(_tabs[id] as Button).set_pressed_no_signal(id == tab)
	_refresh()


func current_tab() -> String:
	return _tab


## Compra una poción ya (sin preguntar; el botón pregunta antes).
func _on_buy() -> void:
	if Progress.buy_potion():
		bought.emit()
	_refresh()


## Vende `n` de un material (todos si n < 0) ya. Devuelve el oro.
func sell(id: String, n: int = -1) -> int:
	var got: int = Progress.sell_mat(id, n)
	if got > 0:
		sold.emit(got)
	_refresh()
	return got


## Para los tests: si la confirmación está a la vista y responderla.
func confirm_visible() -> bool:
	return _confirm.visible


func confirm_text() -> String:
	return _confirm_text.text


func answer(yes: bool) -> void:
	_confirm.visible = false
	if yes and _pending.is_valid():
		_pending.call()


func _ask(text: String, action: Callable) -> void:
	_confirm_text.text = text
	_pending = action
	_confirm.visible = true


func _refresh() -> void:
	_gold.text = str(Progress.banked)
	UiKit.clear(_body)
	if _tab == "comprar":
		_buy_view()
	else:
		_sell_view()


func _buy_view() -> void:
	var cap: int = int(Progress.econ()["pociones_max"])
	var price: int = Progress.potion_price()
	var why: String = tr("SHOP_FULL") if Progress.potions >= cap else (tr("SHOP_NO_GOLD") % (price - Progress.banked) if Progress.banked < price else "")
	_buy_card(POTION, tr("ITEM_POTION"), tr("POTION_HEALS") % (int(CombatData.player()["potion"]["corazones"]) + int(Progress.player_stats()["pocion_corazones"])), tr("SHOP_OWNED") % [Progress.potions, cap], price, Progress.can_buy_potion(), "BuyButton", tr("SHOP_ASK_BUY") % price, _on_buy, why)
	# El pergamino de regreso solo en la tienda (en la posada Rosa vende pociones nada más).
	if not can_sell():
		return
	var smax: int = int(Progress.econ()["pergamino"]["max"])
	var sprice: int = Progress.scroll_price()
	var swhy: String = tr("SHOP_FULL") if Progress.scrolls >= smax else (tr("SHOP_NO_GOLD") % (sprice - Progress.banked) if Progress.banked < sprice else "")
	_buy_card(SCROLL, tr("ITEM_SCROLL"), tr("SCROLL_SHORT"), tr("SHOP_OWNED") % [Progress.scrolls, smax], sprice, Progress.can_buy_scroll(), "BuyScrollButton", tr("SHOP_ASK_SCROLL") % sprice, _on_buy_scroll, swhy)
	# M5.2: las bombas, recién cuando tenés la bolsa (el cofre grande del piso 3).
	if not Progress.has_bombs():
		return
	var bprice: int = Progress.bomb_price()
	var pack: int = int(Progress.econ()["bombas"]["paquete"])
	var bwhy: String = tr("SHOP_FULL") if Progress.bombs >= Progress.bomb_bag else (tr("SHOP_NO_GOLD") % (bprice - Progress.banked) if Progress.banked < bprice else "")
	_buy_card(_bomb_icon(), tr("ITEM_BOMBS") % pack, tr("BOMBS_SHORT"), tr("SHOP_OWNED") % [Progress.bombs, Progress.bomb_bag], bprice, Progress.can_buy_bombs(), "BuyBombsButton", tr("SHOP_ASK_BOMBS") % [pack, bprice], _on_buy_bombs, bwhy)


static func _bomb_icon() -> Texture2D:
	var t := AtlasTexture.new()
	t.atlas = Bomb.TEX
	t.region = Rect2(0, 0, 16, 16)
	return t


func _on_buy_bombs() -> void:
	if Progress.buy_bombs():
		bought.emit()
	_refresh()


## Una tarjeta de compra: ícono grande, nombre, para qué sirve, cuántas llevás, precio y "Comprar" (con confirmación).
## Si no se puede comprar, el motivo en rojo debajo del precio.
func _buy_card(icon: Texture2D, title: String, desc: String, owned: String, price: int, can: bool, button_name: String, ask: String, action: Callable, why: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.card_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	row.add_child(UiKit.icon(icon, 3))
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiText.label(title, UiText.SIZE, UiKit.GOLD))
	info.add_child(UiText.label(desc, UiText.SIZE, UiKit.TEXT))
	info.add_child(UiText.label(owned if why == "" else why, UiText.SIZE, UiKit.MUTED if why == "" else UiKit.BAD))
	row.add_child(info)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(UiKit.price(price, Progress.banked >= price))
	var b := UiKit.button(tr("SHOP_BUY"), Vector2(140, 36), UiKit.GOLD)
	b.name = button_name
	b.disabled = not can
	b.pressed.connect(func() -> void: _ask(ask, action))
	side.add_child(b)
	row.add_child(side)
	_body.add_child(card)


func _on_buy_scroll() -> void:
	if Progress.buy_scroll():
		bought.emit()
	_refresh()


func _sell_view() -> void:
	var any: bool = false
	for id: String in Progress.prog()["materiales"]:
		var n: int = Progress.mat_count(id)
		# R3.1: los materiales de élite (para la forja) y los trofeos no se venden.
		if n <= 0 or int(Progress.prog()["materiales"][id]["precio"]) <= 0:
			continue
		any = true
		var def: Dictionary = Progress.prog()["materiales"][id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiKit.card_style())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		row.add_child(UiKit.icon(load(def["icono"]), 2))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UiText.label("%s × %d" % [tr(def["nombre"]).capitalize(), n], UiText.SIZE, UiKit.TEXT))
		var each := HBoxContainer.new()
		each.add_child(UiKit.price(Progress.mat_price(id)))
		each.add_child(UiText.label(tr("SHOP_EACH"), UiText.SIZE, UiKit.MUTED))
		info.add_child(each)
		row.add_child(info)
		var one := UiKit.button(tr("SHOP_SELL_ONE"), Vector2(96, 36))
		one.pressed.connect(func() -> void: _ask(tr("SHOP_ASK_SELL") % [1, tr(def["nombre"]), Progress.mat_price(id)], func() -> void: sell(id, 1)))
		row.add_child(one)
		var all := UiKit.button(tr("SHOP_SELL_ALL") % (n * Progress.mat_price(id)), Vector2(140, 36), UiKit.GOLD)
		all.pressed.connect(func() -> void: _ask(tr("SHOP_ASK_SELL") % [n, tr(def["nombre"]), n * Progress.mat_price(id)], func() -> void: sell(id)))
		row.add_child(all)
		_body.add_child(card)
	if not any:
		var l := UiText.label(tr("SHOP_NOTHING"), UiText.SIZE, UiKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)


func _build_confirm(panel: Panel) -> void:
	_confirm = ColorRect.new()
	(_confirm as ColorRect).color = Color(0.03, 0.02, 0.05, 0.6)
	_confirm.position = Vector2.ZERO
	_confirm.size = UiKit.SCREEN.size
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(_confirm)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.panel_style())
	box.position = Vector2(UiKit.SCREEN.size.x / 2.0 - 200, 100)
	box.custom_minimum_size = Vector2(400, 0)
	_confirm.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	box.add_child(col)
	_confirm_text = UiText.label("", UiText.SIZE, UiKit.TEXT)
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var no := UiKit.button(tr("NO"), Vector2(120, 38))
	no.pressed.connect(answer.bind(false))
	var yes := UiKit.button(tr("YES"), Vector2(120, 38), UiKit.GOLD)
	yes.pressed.connect(answer.bind(true))
	row.add_child(no)
	row.add_child(yes)
	col.add_child(row)
	_confirm.visible = false


static func panel_style() -> StyleBoxFlat:
	return UiKit.panel_style()
