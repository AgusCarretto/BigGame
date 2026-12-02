class_name Storage
## El cofre de guardado (Progress.storage): el de tu casa y el de la plaza abren el mismo. Lo que está adentro nunca se
## pierde. Se guarda y se saca oro, materiales, objetos (los que no tenés puestos), pociones y pergaminos.
## "Encima" es lo que llevás: Progress.banked, mats, items, potions y scrolls.

static func gold() -> int:
	return int(Progress.storage.get("oro", 0))


## Guarda oro (lo que pidas, como mucho lo que llevás). Devuelve cuánto guardó.
static func deposit_gold(n: int) -> int:
	var k: int = clampi(n, 0, Progress.banked)
	Progress.banked -= k
	Progress.storage["oro"] = gold() + k
	return k


static func withdraw_gold(n: int) -> int:
	var k: int = clampi(n, 0, gold())
	Progress.storage["oro"] = gold() - k
	Progress.banked += k
	return k


static func mat(id: String) -> int:
	return int((Progress.storage["materiales"] as Dictionary).get(id, 0))


static func deposit_mat(id: String, n: int = 1) -> int:
	var k: int = clampi(n, 0, Progress.mat_count(id))
	Progress.mats[id] = Progress.mat_count(id) - k
	Progress.storage["materiales"][id] = mat(id) + k
	return k


static func withdraw_mat(id: String, n: int = 1) -> int:
	var k: int = clampi(n, 0, mat(id))
	Progress.storage["materiales"][id] = mat(id) - k
	Progress.mats[id] = Progress.mat_count(id) + k
	return k


static func items() -> Array:
	return Progress.storage["objetos"]


## Guarda el objeto `index` de lo que llevás (lo puesto no se puede guardar). Devuelve si se pudo.
static func deposit_item(index: int) -> bool:
	if index < 0 or index >= Progress.items.size() or Progress.is_equipped(index):
		return false
	var it: Dictionary = (Progress.items[index] as Dictionary).duplicate()
	it.erase("bolsa")
	Progress.remove_items(func(i: int) -> bool: return i == index)
	items().append(it)
	return true


static func withdraw_item(index: int) -> bool:
	if index < 0 or index >= items().size():
		return false
	var it: Dictionary = items()[index]
	items().remove_at(index)
	Progress.items.append(it)
	return true


## Pociones y pergaminos: "pociones" o "pergaminos".
static func count(kind: String) -> int:
	return int(Progress.storage.get(kind, 0))


static func carried(kind: String) -> int:
	return Progress.potions if kind == "pociones" else Progress.scrolls


static func _set_carried(kind: String, n: int) -> void:
	if kind == "pociones":
		Progress.potions = n
	else:
		Progress.scrolls = n


static func carry_max(kind: String) -> int:
	return int(Progress.econ()["pociones_max"]) if kind == "pociones" else int(Progress.econ()["pergamino"]["max"])


static func deposit(kind: String, n: int = 1) -> int:
	var k: int = clampi(n, 0, carried(kind))
	_set_carried(kind, carried(kind) - k)
	Progress.storage[kind] = count(kind) + k
	return k


## Sacar pociones o pergaminos: hasta lo que se puede llevar encima.
static func withdraw(kind: String, n: int = 1) -> int:
	var k: int = clampi(n, 0, mini(count(kind), carry_max(kind) - carried(kind)))
	Progress.storage[kind] = count(kind) - k
	_set_carried(kind, carried(kind) + k)
	return k
