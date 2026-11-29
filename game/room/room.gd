class_name Room
extends Node2D
## Sala de mazmorra armada desde un plano de texto (data/rooms/*.txt) con los tiles de data/art/tiles.json.
## Plano: W pared (tope), A/B cara de la pared (arriba y abajo), T antorcha sobre la cara, . piso,
## P columna (es la base; ocupa también los dos tiles de arriba), S jugador, E enemigo.

const WALL_LAYER: int = 1
const TILES_PATH: String = "res://data/art/tiles.json"
const AMBIENT: Color = Color(0.62, 0.58, 0.72)
const TORCH_SCENE: PackedScene = preload("res://game/room/torch.tscn")

@export_file("*.txt") var layout_path: String = "res://data/rooms/combate.txt"

var _tile: int = 32
var _size: Vector2i
var _player_spawn: Vector2
var _enemy_spawns: Array[Vector2] = []
var _ids: Dictionary = {} # nombre del tile -> coordenada en el atlas


func _ready() -> void:
	y_sort_enabled = true
	var tiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TILES_PATH))
	var rows: PackedStringArray = FileAccess.get_file_as_string(layout_path).strip_edges().split("\n")
	_build(tiles["mazmorra"], rows)


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_size * _tile))


func player_spawn() -> Vector2:
	return _player_spawn


func enemy_spawns() -> Array[Vector2]:
	return _enemy_spawns


func _build(atlas: Dictionary, rows: PackedStringArray) -> void:
	_tile = int(atlas["tamano"])
	for n: String in atlas["tiles"]:
		_ids[n] = Vector2i(atlas["tiles"][n][0], atlas["tiles"][n][1])
	var tileset := _make_tileset(atlas)
	var floor_layer := TileMapLayer.new()
	floor_layer.name = "Floor"
	floor_layer.tile_set = tileset
	floor_layer.z_index = -10 # el piso siempre abajo; personajes y paredes se ordenan por Y en la sala
	var walls := TileMapLayer.new()
	walls.name = "Walls"
	walls.tile_set = tileset
	walls.z_index = -9
	add_child(floor_layer)
	add_child(walls)
	_size = Vector2i(rows[0].strip_edges().length(), rows.size())
	for y: int in rows.size():
		var row: String = rows[y].strip_edges()
		for x: int in row.length():
			var c: String = row[x]
			var cell := Vector2i(x, y)
			var center := (Vector2(cell) + Vector2(0.5, 0.5)) * _tile
			floor_layer.set_cell(cell, 0, _ids["piso_%d%d" % [x % 3, y % 3]])
			match c:
				"W":
					walls.set_cell(cell, 0, _ids["pared_tope"])
				"A", "T":
					walls.set_cell(cell, 0, _ids["pared_cara_1"])
					if c == "T":
						var torch: Node2D = TORCH_SCENE.instantiate()
						torch.position = center
						add_child(torch)
				"B":
					walls.set_cell(cell, 0, _ids["pared_cara_2"])
				"P":
					walls.set_cell(cell, 0, _ids["columna_2"])
					walls.set_cell(cell + Vector2i.UP, 0, _ids["columna_1"])
					walls.set_cell(cell + Vector2i.UP * 2, 0, _ids["columna_0"])
				"S":
					_player_spawn = center
				"E":
					_enemy_spawns.append(center)
	var ambient := CanvasModulate.new()
	ambient.color = AMBIENT
	add_child(ambient)


## Un TileSet con un solo atlas; todo tile que no es piso choca (capa WALL_LAYER).
func _make_tileset(atlas: Dictionary) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(_tile, _tile)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, WALL_LAYER)
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(atlas["png"])
	src.texture_region_size = Vector2i(_tile, _tile)
	ts.add_source(src, 0)
	var h: float = _tile / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for n: String in _ids:
		src.create_tile(_ids[n])
		if not n.begins_with("piso"):
			var data: TileData = src.get_tile_data(_ids[n], 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, square)
	return ts
