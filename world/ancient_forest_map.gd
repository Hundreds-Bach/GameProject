@tool
extends Node2D

const SOURCE_GRASS: int = 0
const SOURCE_PATH: int = 1
const SOURCE_DECOR: int = 2

const MAP_MIN_X: int = -24
const MAP_MAX_X: int = 58
const MAP_MIN_Y: int = -18
const MAP_MAX_Y: int = 38

@onready var _ground_layer: TileMapLayer = $GroundLayer
@onready var _decor_layer: TileMapLayer = $DecorLayer


func _ready() -> void:
	if _ground_layer == null or _decor_layer == null:
		return
	if _ground_layer.get_used_cells().is_empty():
		_populate_ancient_forest()


func _populate_ancient_forest() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42026

	# 1. Fill base forest grass across the playable area
	for y: int in range(MAP_MIN_Y, MAP_MAX_Y + 1):
		for x: int in range(MAP_MIN_X, MAP_MAX_X + 1):
			_ground_layer.set_cell(Vector2i(x, y), SOURCE_GRASS, Vector2i(0, 0))

	# 2. Paint a starter dirt clearing around player spawn (240, 140) -> tile (15, 8)
	_paint_dirt_rect(Vector2i(13, 7), Vector2i(17, 10), rng)

	# 3. Paint winding ancient dirt trails branching east (toward Golem) and west (toward woods)
	_paint_dirt_rect(Vector2i(17, 8), Vector2i(26, 9), rng)
	_paint_dirt_rect(Vector2i(6, 8), Vector2i(13, 9), rng)
	_paint_dirt_rect(Vector2i(14, 10), Vector2i(16, 16), rng)

	# 4. Scatter non-blocking pixel details on DecorLayer (grass tufts, wildflowers, pebbles, mushrooms)
	var grass_tufts: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	var wildflowers: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
	var tall_flowers: Array[Vector2i] = [
		Vector2i(0, 8), Vector2i(1, 8),
		Vector2i(0, 9), Vector2i(1, 9),
		Vector2i(0, 10), Vector2i(1, 10),
	]

	for y: int in range(MAP_MIN_Y + 2, MAP_MAX_Y - 1):
		for x: int in range(MAP_MIN_X + 2, MAP_MAX_X - 1):
			var cell: Vector2i = Vector2i(x, y)
			# Skip dirt path tiles for grass/flower decor
			if _ground_layer.get_cell_source_id(cell) == SOURCE_PATH:
				continue
			var roll: float = rng.randf()
			if roll < 0.08:
				_decor_layer.set_cell(cell, SOURCE_DECOR, grass_tufts[rng.randi() % grass_tufts.size()])
			elif roll < 0.115:
				_decor_layer.set_cell(cell, SOURCE_DECOR, wildflowers[rng.randi() % wildflowers.size()])
			elif roll < 0.13:
				_decor_layer.set_cell(cell, SOURCE_DECOR, Vector2i(0, 4)) # pebbles
			elif roll < 0.142:
				_decor_layer.set_cell(cell, SOURCE_DECOR, tall_flowers[rng.randi() % tall_flowers.size()])
			elif roll < 0.148:
				_decor_layer.set_cell(cell, SOURCE_DECOR, Vector2i(2, 7)) # mushroom


func _paint_dirt_rect(top_left: Vector2i, bottom_right: Vector2i, rng: RandomNumberGenerator) -> void:
	var pebble_variants: Array[Vector2i] = [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5)]
	for y: int in range(top_left.y, bottom_right.y + 1):
		for x: int in range(top_left.x, bottom_right.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			var atlas_coord: Vector2i = Vector2i(1, 1)
			if x == top_left.x and y == top_left.y:
				atlas_coord = Vector2i(0, 0)
			elif x == bottom_right.x and y == top_left.y:
				atlas_coord = Vector2i(2, 0)
			elif x == top_left.x and y == bottom_right.y:
				atlas_coord = Vector2i(0, 2)
			elif x == bottom_right.x and y == bottom_right.y:
				atlas_coord = Vector2i(2, 2)
			elif y == top_left.y:
				atlas_coord = Vector2i(1, 0)
			elif y == bottom_right.y:
				atlas_coord = Vector2i(1, 2)
			elif x == top_left.x:
				atlas_coord = Vector2i(0, 1)
			elif x == bottom_right.x:
				atlas_coord = Vector2i(2, 1)
			elif rng.randf() < 0.22:
				atlas_coord = pebble_variants[rng.randi() % pebble_variants.size()]

			_ground_layer.set_cell(cell, SOURCE_PATH, atlas_coord)
