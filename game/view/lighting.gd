class_name Lighting
extends RefCounted
## R3.4a: luz 2D de la mazmorra (camino A de docs/capturas-muestra-grafica/README.md).
## - Las texturas de las salas llevan su mapa de normales (CanvasTexture). Los mapas se hacen de antemano con
##   tools/arte/normales.js (lo corre importar.js) en assets/normales/<misma ruta>_n.png.
## - Cada receta de la zona 1 trae "luz2d": el ambiente más oscuro y las antorchas más fuertes y bajas (la altura de
##   la luz hace que las juntas y los bordes tomen relieve). Lighting.recipe() los aplica sobre la receta.
## - Solo se ven las luces de la sala donde está el jugador (y la que queda atrás mientras la cámara se desliza).
## La calidad "baja" deja la mazmorra como antes de R3.4a. Valores en data/luz.json.

const PATH: String = "res://data/luz.json"
const NORMALS_DIR: String = "res://assets/normales/"

static var _cfg: Dictionary = {}
const FLAT_SHADER: Shader = preload("res://game/view/flat_normal.gdshader")

static var _cache: Dictionary = {} # textura -> CanvasTexture (o la misma si no tiene normales)
static var _flat: ShaderMaterial = null
## Para herramientas y tests: "alta" o "baja" ("" = la de Opciones).
static var forced: String = ""


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _cfg


## "alta" o "baja": la forzada, la elegida en Opciones o la de este dispositivo.
static func quality() -> String:
	if forced != "":
		return forced
	var settings: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("/root/Settings") if Engine.get_main_loop() is SceneTree else null
	var chosen: String = str(settings.get("light_quality")) if settings and settings.get("light_quality") != null else ""
	if chosen == "alta" or chosen == "baja":
		return chosen
	return default_quality()


## La calidad de fábrica: en el celular (web en un teléfono, Android, iOS) la de "celular"; si no, la de "pc".
static func default_quality() -> String:
	var mobile: bool = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	return str(cfg()["por_defecto"]["celular" if mobile else "pc"])


static func on() -> bool:
	return quality() == "alta"


## La receta con los valores de "luz2d" aplicados (si la luz 2D está prendida y la receta los trae). No toca la original.
static func recipe(rec: Dictionary) -> Dictionary:
	if not on() or not rec.has("luz2d"):
		return rec
	var r: Dictionary = rec.duplicate(true)
	var l2: Dictionary = r["luz2d"]
	(r["luz"] as Dictionary).merge(l2.get("luz", {}), true)
	if r.has("antorcha"):
		(r["antorcha"]["luz"] as Dictionary).merge(l2.get("antorcha", {}), true)
		if r["antorcha"].has("laterales"):
			(r["antorcha"]["laterales"] as Dictionary).merge(l2.get("laterales", {}), true)
	# R3.5: el tinte de las columnas con la luz 2D (el gris azulado del osario, bajo el ambiente cálido, quedaba verde).
	if r.has("columna") and l2.has("columna"):
		(r["columna"] as Dictionary).merge(l2["columna"], true)
	r["_luz2d"] = true
	return r


## R3.5: los valores de la luz 2D de los interiores (data/luz.json → "interiores"), o vacío si está apagada.
static func interior() -> Dictionary:
	if not on():
		return {}
	return cfg().get("interiores", {})


## R3.5: deja visibles solo las luces cuyo alcance toca `view` (lo que muestra la cámara). Como show_lights_in, solo
## vuelve a prender las que apagó ella. Devuelve cuántas quedan prendidas.
static func show_lights_near(root: Node, view: Rect2) -> int:
	var shown: int = 0
	for l: Node in root.find_children("*", "PointLight2D", true, false):
		var light := l as PointLight2D
		var reach: float = 0.0
		if light.texture != null:
			reach = maxf(light.texture.get_width(), light.texture.get_height()) * light.texture_scale / 2.0
		var inside: bool = Rect2(light.global_position - Vector2.ONE * reach, Vector2.ONE * reach * 2.0).intersects(view)
		if inside and light.has_meta("_luz_oculta"):
			light.remove_meta("_luz_oculta")
			light.visible = true
		elif not inside and light.visible:
			light.set_meta("_luz_oculta", true)
			light.visible = false
		shown += 1 if light.visible else 0
	return shown


## La textura con su mapa de normales, si hay uno en assets/normales/. Si no, la misma.
static func with_normals(tex: Texture2D) -> Texture2D:
	if tex == null or tex is CanvasTexture or tex.resource_path == "":
		return tex
	if _cache.has(tex):
		return _cache[tex]
	var normal: String = NORMALS_DIR + tex.resource_path.trim_prefix("res://assets/").get_basename() + "_n.png"
	var out: Texture2D = tex
	if ResourceLoader.exists(normal):
		var ct := CanvasTexture.new()
		ct.diffuse_texture = tex
		ct.normal_texture = load(normal)
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		out = ct
	_cache[tex] = out
	return out


## Suelta la caché de mapas de normales (al cambiar de lugar). Lo que se sigue viendo los conserva; lo que quedó atrás
## (la mazmorra al volver a la aldea) se libera de la memoria de video con su sala.
static func release() -> void:
	_cache.clear()


## Cuántas texturas hay en la caché (tests).
static func cached() -> int:
	return _cache.size()


## R3.5: el material de normal plana (para lo dibujado por código que figura en data/luz.json → normal_plana).
static func flat_material() -> ShaderMaterial:
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = FLAT_SHADER
	return _flat


## Si lo dibujado por este nodo recibe la luz como el piso (su clase o su nombre está en normal_plana).
static func wants_flat(node: Node) -> bool:
	if node.has_meta("normal_plana"):
		return true
	var names: Array = cfg().get("normal_plana", [])
	if names.has(str(node.name)):
		return true
	var script: Script = node.get_script()
	return script != null and names.has(str(script.get_global_name()))


## Pone las normales a todo lo que ya está armado debajo de `root` (sprites y tiles sin material propio) y la normal
## plana a lo dibujado que la pide. Devuelve cuántas texturas o nodos cambió.
static func dress(root: Node) -> int:
	var n: int = 0
	var seen: Dictionary = {}
	for node: Node in root.find_children("*", "", true, false):
		if node is CanvasItem and not node is Sprite2D and (node as CanvasItem).material == null and wants_flat(node):
			(node as CanvasItem).material = flat_material()
			n += 1
		elif node is Sprite2D:
			var s := node as Sprite2D
			if s.material != null:
				continue
			var t: Texture2D = with_normals(s.texture)
			if t != s.texture:
				s.texture = t
				n += 1
		elif node is TileMapLayer:
			var ts: TileSet = (node as TileMapLayer).tile_set
			if ts == null or seen.has(ts):
				continue
			seen[ts] = true
			for i: int in ts.get_source_count():
				var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
				if src == null:
					continue
				var t: Texture2D = with_normals(src.texture)
				if t != src.texture:
					src.texture = t
					n += 1
	return n


## Deja visibles solo las luces de las salas que se ven: las que son de una sala (`rooms`, sus nodos, o un nodo con
## la meta "luz_sala" que apunta a una), si esa sala está en `seen`; las sueltas (piezas, enemigos, cofres), si caen
## dentro de `areas` con un margen chico. Solo vuelve a prender las que apagó ella (meta "_luz_oculta"): una luz que
## el juego apagó a propósito (el sello roto del Rey) sigue apagada.
static func show_lights_in(root: Node, rooms: Array[Node], seen: Array[Node], areas: Array[Rect2]) -> int:
	var margin: float = float(cfg().get("margen_luces", 16))
	var shown: int = 0
	for l: Node in root.find_children("*", "PointLight2D", true, false):
		var light := l as PointLight2D
		var owner_room: Node = null
		var up: Node = light.get_parent()
		while up != null and up != root:
			if rooms.has(up):
				owner_room = up
				break
			if up.has_meta("luz_sala"):
				owner_room = up.get_meta("luz_sala")
				break
			up = up.get_parent()
		var inside: bool = false
		if owner_room != null:
			inside = seen.has(owner_room)
		else:
			for a: Rect2 in areas:
				if a.grow(margin).has_point(light.global_position):
					inside = true
					break
		if inside and light.has_meta("_luz_oculta"):
			light.remove_meta("_luz_oculta")
			light.visible = true
		elif not inside and light.visible:
			light.set_meta("_luz_oculta", true)
			light.visible = false
		shown += 1 if light.visible else 0
	return shown
