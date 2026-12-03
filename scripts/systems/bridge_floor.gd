@tool
class_name BridgeFloor
extends TileMapLayer
## Chão feito de tiles, sobre o vazio (a ponte de pilares sobre o lago de lava).
## Com uma BridgeFloor na fase, todo ponto SEM tile nela é buraco: o player e os
## inimigos caem ali, igual a um Hole. Os Holes avulsos continuam valendo.
## Só a camada com este script conta como chão; camadas de enfeite (sombra, borda) não.

## No jogo, esconde os tiles e o LevelTheme desenha o chão procedural (BridgeSurface)
## no lugar. No editor os tiles continuam visíveis para montar a fase.
@export var procedural_look: bool = true

static var _all: Array[BridgeFloor] = []


func _ready() -> void:
	if procedural_look and not Engine.is_editor_hint():
		visible = false


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


## Há uma BridgeFloor na fase e o ponto (global) não está sobre nenhuma.
static func is_void(point: Vector2) -> bool:
	if _all.is_empty():
		return false
	for layer in _all:
		if layer.has_floor(point):
			return false
	return true


func has_floor(point: Vector2) -> bool:
	return get_cell_source_id(local_to_map(to_local(point))) != -1


## Um retângulo (global) por ilha de tiles ligados. Serve para o cenário desenhar
## a lateral de rocha dos pilares e para espalhar enfeites.
func get_floor_rects() -> Array[Rect2]:
	var cells := {}
	for cell in get_used_cells():
		cells[cell] = true
	var rects: Array[Rect2] = []
	var seen := {}
	var tile := Vector2(tile_set.tile_size) if tile_set else Vector2(16, 16)
	for start: Vector2i in cells:
		if seen.has(start):
			continue
		var low := start
		var high := start
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		while not stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
			high = Vector2i(maxi(high.x, cell.x), maxi(high.y, cell.y))
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := cell + step
				if cells.has(next) and not seen.has(next):
					seen[next] = true
					stack.append(next)
		var top_left := to_global(Vector2(low) * tile)
		rects.append(Rect2(top_left, Vector2(high - low + Vector2i.ONE) * tile))
	return rects
