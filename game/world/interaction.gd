class_name Interaction
extends Node
## Decide qué se puede usar ahora: el Interactable más cercano a los pies del jugador, dentro de su alcance, mientras
## el jugador está libre (no pegando, esquivando ni muerto). Le muestra el globito, se lo pasa al jugador (el botón
## de ataque lo usa en vez de pegar) y avisa a los controles táctiles para que el botón diga "Hablar", "Entrar"...

signal focus_changed(target: Interactable)

## R3.8a: lo que corta la vista para usar algo (además de chocar): paredes, rejas, puertas cerradas, pozos y el
## barranco de la región. Los muebles, columnas y mostradores no: se habla por encima del mostrador.
const SIGHT_LAYER: int = 8
## El rayo termina unos píxeles antes del objeto: algunos están metidos en su propia pared (palancas, puertas).
const SIGHT_MARGIN: float = 6.0

var player: Player
var focused: Interactable


func _ready() -> void:
	add_to_group(&"interaction")


func _physics_process(_delta: float) -> void:
	refresh()


## R3.8a: si desde `from` se ve el objeto, sin pared, reja, puerta, pozo ni barranco en el medio (los cuerpos del
## propio objeto no cuentan: la reja con cerrojo se abre aunque su rayo la toque).
static func in_sight(from: Vector2, it: Interactable) -> bool:
	var to: Vector2 = it.global_position
	var d: float = from.distance_to(to)
	if d <= SIGHT_MARGIN or not it.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters2D.create(from, from.move_toward(to, d - SIGHT_MARGIN), SIGHT_LAYER)
	q.exclude = own_bodies(it)
	return it.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## Los cuerpos que son del objeto: sus dos ancestros y los hermanos y primos que chocan (la reja, la puerta, la palanca).
static func own_bodies(it: Interactable) -> Array[RID]:
	var out: Array[RID] = []
	var n: Node = it.get_parent()
	for _k: int in 2:
		# Los contenedores grandes (la sala, el piso, la región, la casa, Main) no son del objeto.
		if n == null or n is Room or n is DungeonFloor or n is Village or n is Interior or n is Main:
			break
		if n is CollisionObject2D:
			out.append((n as CollisionObject2D).get_rid())
		for c: Node in n.get_children():
			if c is CollisionObject2D:
				out.append((c as CollisionObject2D).get_rid())
		n = n.get_parent()
	return out


## Recalcula el foco ya (también lo hace solo en cada paso de física).
func refresh() -> void:
	# R3.8b: mientras empuja una piedra, la piedra sigue en foco (el botón "Empujar" no se esconde bajo el dedo).
	if is_instance_valid(player) and player.state == Player.State.PUSH:
		return
	var best: Interactable = null
	if is_instance_valid(player) and player.state == Player.State.FREE:
		var best_d: float = INF
		for n: Node in get_tree().get_nodes_in_group(&"interactables"):
			var it := n as Interactable
			if it == null or not it.enabled or not it.is_visible_in_tree() or it.is_queued_for_deletion():
				continue
			var d: float = player.global_position.distance_to(it.global_position)
			if d <= it.reach and d < best_d and in_sight(player.global_position, it):
				best = it
				best_d = d
	if best == focused and (best == null or is_instance_valid(best)):
		return
	if is_instance_valid(focused):
		focused.set_focused(false)
	focused = best
	if focused:
		focused.set_focused(true)
	if is_instance_valid(player):
		player.interact_target = focused
	focus_changed.emit(focused)


## Si un punto de la pantalla cae sobre el globito que se está viendo.
func bubble_hit(screen_pos: Vector2) -> bool:
	return is_instance_valid(focused) and focused.bubble_screen_rect().has_point(screen_pos)
