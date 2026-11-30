class_name Interaction
extends Node
## Decide qué se puede usar ahora: el Interactable más cercano a los pies del jugador, dentro de su alcance, mientras
## el jugador está libre (no pegando, esquivando ni muerto). Le muestra el globito, se lo pasa al jugador (el botón
## de ataque lo usa en vez de pegar) y avisa a los controles táctiles para que el botón diga "Hablar", "Entrar"...

signal focus_changed(target: Interactable)

var player: Player
var focused: Interactable


func _ready() -> void:
	add_to_group(&"interaction")


func _physics_process(_delta: float) -> void:
	refresh()


## Recalcula el foco ya (también lo hace solo en cada paso de física).
func refresh() -> void:
	var best: Interactable = null
	if is_instance_valid(player) and player.state == Player.State.FREE:
		var best_d: float = INF
		for n: Node in get_tree().get_nodes_in_group(&"interactables"):
			var it := n as Interactable
			if it == null or not it.enabled or not it.is_visible_in_tree() or it.is_queued_for_deletion():
				continue
			var d: float = player.global_position.distance_to(it.global_position)
			if d <= it.reach and d < best_d:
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
