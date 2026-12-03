class_name PlantScatter
extends Node2D
## Espalha mato, caixotes, pedras e crânios pelo chão da fase, longe de paredes, buracos, espinhos,
## portões, checkpoints, inimigos e do ponto de partida. A semente é fixa:
## a fase tem sempre o mesmo mato. Precisa vir DEPOIS do chão e dos inimigos na fase.

## Matos por 1000 unidades quadradas de chão.
@export var density: float = 0.35
## Caixotes velhos, pedras e crânios: mesma unidade da densidade do mato.
@export var crate_density: float = 0.08
@export var rock_density: float = 0.12
@export var skull_density: float = 0.04
@export var seed_value: int = 1
## Distância mínima das bordas do chão e entre matos.
@export var edge_margin: float = 14.0
@export var min_spacing: float = 16.0
## Folga extra ao redor de perigos e objetos.
@export var avoid_margin: float = 12.0
@export var enemy_clearance: float = 26.0

var plants: Array[Plant] = []



func _ready() -> void:
	# Os irmãos ainda estão entrando na árvore.
	_scatter.call_deferred()


func _scatter() -> void:
	var level := get_parent()
	var floors: Array[Rect2] = []
	var avoid: Array[Rect2] = []
	for child in level.get_children():
		if child is Polygon2D and child.name.begins_with("Floor"):
			floors.append(_bounds(child))
		elif child is BridgeFloor:
			floors.append_array(child.get_floor_rects())
		# A arena é só uma área de gatilho: o mato pode crescer dentro dela.
		elif (child is Node2D and not child is ArenaZone and not child is FireBarrier
				and child.get("size") is Vector2):
			var box: Vector2 = child.get("size")
			avoid.append(Rect2(child.position - box * 0.5, box).grow(avoid_margin))
	var points: Array[Vector2] = []
	for node in level.find_children("*", "Enemy", true, false):
		points.append((node as Node2D).global_position)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		points.append(player.global_position)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed: Array[Vector2] = []
	var makers: Array = [
		[density, func() -> Plant: return Plant.new()],
		[crate_density, func() -> Plant: return _prop(Prop.Kind.CRATE, 2)],
		[rock_density, func() -> Plant: return _prop(Prop.Kind.ROCK, 1)],
		[skull_density, func() -> Plant: return _prop(Prop.Kind.SKULL, 1)],
	]
	for maker in makers:
		for rect in floors:
			var target := roundi(rect.get_area() / 1000.0 * maker[0])
			var inner := rect.grow(-edge_margin)
			if inner.size.x <= 0.0 or inner.size.y <= 0.0:
				continue
			for attempt in target * 6:
				if target <= 0:
					break
				var spot := Vector2(rng.randf_range(inner.position.x, inner.end.x),
						rng.randf_range(inner.position.y, inner.end.y)).round()
				if _blocked(spot, avoid, points, placed, floors, rect):
					continue
				placed.append(spot)
				target -= 1
				var plant: Plant = maker[1].call()
				plant.position = spot
				add_child(plant)
				plants.append(plant)


func _prop(kind: Prop.Kind, hits: int) -> Prop:
	var prop := Prop.new()
	prop.kind = kind
	prop.hits = hits
	return prop


func _blocked(spot: Vector2, avoid: Array[Rect2], points: Array[Vector2],
		placed: Array[Vector2], floors: Array[Rect2], own: Rect2) -> bool:
	# Chão de outra peça por cima deste não pode esconder o mato.
	for rect in floors:
		if rect != own and rect.grow(2.0).has_point(spot):
			return true
	for rect in avoid:
		if rect.has_point(spot):
			return true
	for point in points:
		if point.distance_to(spot) < enemy_clearance:
			return true
	for other in placed:
		if other.distance_to(spot) < min_spacing:
			return true
	return false


func _bounds(polygon: Polygon2D) -> Rect2:
	var rect := Rect2(polygon.polygon[0], Vector2.ZERO)
	for point in polygon.polygon:
		rect = rect.expand(point)
	rect.position += polygon.position
	return rect
