class_name Cooldown
extends RefCounted
## Recarga por tiempo. El dueño llama a tick(delta).

var duration: float = 0.0
var left: float = 0.0


func start(seconds: float) -> void:
	duration = maxf(0.0, seconds)
	left = duration


func tick(delta: float) -> void:
	left = maxf(0.0, left - delta)


func ready() -> bool:
	return left <= 0.0


## 0 recién empezada, 1 lista.
func progress() -> float:
	return 1.0 if duration <= 0.0 else 1.0 - left / duration
