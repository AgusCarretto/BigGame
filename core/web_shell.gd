class_name WebShell
extends RefCounted
## El juego le cuenta a su página web (web/shell.html) en qué paso va, con la memoria de ese momento.
##
## La página lo usa para tres cosas:
## - saber que el juego arrancó de verdad (si no llega "titulo" a tiempo, muestra en qué paso se quedó);
## - dejar anotado el último paso en sessionStorage: si iOS cierra la pestaña por memoria y la recarga, la página
##   avisa "la vez anterior se cerró en el paso X";
## - el texto del error que se puede capturar (paso, mensaje, navegador y versión).
## Fuera de la web no hace nada. Código reutilizable: no depende de nada de res://game/.

## Lo último que se avisó (también fuera de la web: lo miran los tests).
static var last_step: String = ""


static func step(name: String) -> void:
	last_step = name
	if not OS.has_feature("web"):
		return
	var info: Dictionary = memory()
	JavaScriptBridge.eval("window.bgPaso && window.bgPaso(%s, %s)" % [JSON.stringify(name), JSON.stringify(info)], true)


## La memoria del motor ahora, en MB: estática (CPU), texturas y video (GPU).
static func memory() -> Dictionary:
	return {
		"estatica": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"texturas": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		"video": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
	}
