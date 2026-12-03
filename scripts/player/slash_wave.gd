class_name SlashWave
extends Node2D
## Onda de corte (poder base do Hype): meia-lua que voa reto, atravessa inimigos,
## destrói projéteis e para em paredes. Passa sobre buracos.

signal hit_enemy(enemy: Enemy)
signal projectile_destroyed(at: Vector2)
signal projectile_deflected(at: Vector2)

var direction: Vector2 = Vector2.RIGHT
var speed: float = 260.0
var max_distance: float = 160.0
var damage: int = 2
var knockback: float = 120.0
## Meia-largura da onda (alcance para os lados).
var hit_radius: float = 9.0
var color: Color = Color(0.6, 1.0, 1.0, 0.9)

var _traveled: float = 0.0
var _hits: Array[Node] = []
var _shape: Polygon2D


func _ready() -> void:
	rotation = direction.angle()
	_shape = Polygon2D.new()
	_shape.polygon = _crescent(hit_radius + 2.0)
	_shape.color = color
	add_child(_shape)


func _physics_process(delta: float) -> void:
	var from := global_position
	var step := minf(speed * delta, max_distance - _traveled)
	var to := from + direction * step
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		to = wall.position
	for shot in get_tree().get_nodes_in_group("enemy_projectiles"):
		if _near_segment(shot.global_position, from, to, hit_radius + 3.0):
			if shot.has_method("deflect"):
				shot.deflect()
				projectile_deflected.emit(shot.global_position)
			else:
				projectile_destroyed.emit(shot.global_position)
				shot.queue_free()
	_break_plants(from, to)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if _hits.has(enemy) or not enemy.is_alive():
			continue
		if _near_segment(enemy.global_position, from, to, hit_radius + enemy.radius):
			_hits.append(enemy)
			if enemy.take_hit(damage, direction * knockback):
				hit_enemy.emit(enemy)
	_traveled += from.distance_to(to)
	global_position = to
	# Some aos poucos no fim do alcance.
	modulate.a = clampf((max_distance - _traveled) / 40.0, 0.0, 1.0)
	if not wall.is_empty() or _traveled >= max_distance - 0.01:
		queue_free()


func _near_segment(point: Vector2, from: Vector2, to: Vector2, distance: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(point, from, to).distance_to(point) <= distance


## Meia-lua virada para a frente (+X), da largura da onda.
func _crescent(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half := deg_to_rad(75.0)
	for i in 9:
		points.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * radius)
	for i in 9:
		var angle := lerpf(half, -half, i / 8.0)
		points.append(Vector2.from_angle(angle) * radius * 0.55 + Vector2(-radius * 0.35, 0))
	return points


## O mato no caminho é cortado; o disparo continua.
func _break_plants(from: Vector2, to: Vector2) -> void:
	for node in get_tree().get_nodes_in_group("breakables"):
		var plant := node as Plant
		if plant and Geometry2D.get_closest_point_to_segment(plant.global_position, from, to).distance_to(plant.global_position) <= plant.radius + hit_radius:
			plant.smash(direction)
