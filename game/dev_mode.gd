class_name DevMode
extends RefCounted
## Modo de desarrollo: habilita el menú de desarrollo (pisos, salas de prueba, áreas de golpe, abrir puertas).
##
## Solo existe fuera del build exportado: corriendo desde el editor o con el binario del editor (`OS.has_feature
## ("editor")`), o con `-- --dev`. Un juego exportado (itch, celular) nunca lo tiene, ni con el gesto oculto.
## Cómo se abre el menú de desarrollo cuando está habilitado: F10, o tocar 5 veces seguidas la versión que se ve
## al pie del Menú del juego.

## Para los tests: fuerza el valor (null = el de verdad).
static var forced: Variant = null


static func enabled() -> bool:
	if forced != null:
		return bool(forced)
	return OS.has_feature("editor") or OS.get_cmdline_user_args().has("--dev")
