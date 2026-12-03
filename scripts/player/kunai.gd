class_name Kunai
extends Node2D
## Projétil do player. Para em paredes e no primeiro inimigo; passa sobre buracos.

signal hit_enemy(enemy: Enemy)

var direction: Vector2 = Vector2.RIGHT
var speed: float = 360.0
var damage: int = 1
var knockback: float = 80.0
var lifetime: float = 0.6
var hit_radius: float = 4.0
var color: Color = Color(0.85, 0.95, 1.0)


func _ready() -> void:
	rotation = direction.angle()
	var blade := Polygon2D.new()
	# Gota d'água do jato.
	blade.polygon = PackedVector2Array([Vector2(6, 0), Vector2(2, -2.5), Vector2(-3, -2), Vector2(-5, 0), Vector2(-3, 2), Vector2(2, 2.5)])
	blade.color = color
	add_child(blade)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	var from := global_position
	var to := from + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		to = wall.position
	_break_plants(from, to)
	# Testa o trecho percorrido, para não atravessar inimigos em alta velocidade.
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.is_alive():
			continue
		var closest := Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if closest.distance_to(enemy.global_position) <= enemy.radius + hit_radius:
			if enemy.take_hit(damage, direction * knockback):
				hit_enemy.emit(enemy)
			queue_free()
			return
	global_position = to
	if not wall.is_empty():
		queue_free()


## O mato no caminho é cortado; o disparo continua.
func _break_plants(from: Vector2, to: Vector2) -> void:
	for node in get_tree().get_nodes_in_group("breakables"):
		var plant := node as Plant
		if plant and Geometry2D.get_closest_point_to_segment(plant.global_position, from, to).distance_to(plant.global_position) <= plant.radius + hit_radius:
			plant.smash(direction)
