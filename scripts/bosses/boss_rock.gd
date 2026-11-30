class_name BossRock
extends Node2D
## Pedra solta pela batida do boss. Machuca o player; a katana a devolve para o boss,
## tirando vida mesmo fora da janela de dano.

var direction: Vector2 = Vector2.LEFT
var speed: float = 65.0
var return_speed: float = 280.0
var damage: int = 2
var lifetime: float = 5.0
var radius: float = 5.0
var color: Color = Color(0.9, 0.82, 0.55)
var deflected_color: Color = Color.WHITE
## Boss que recebe a pedra devolvida.
var target: Boss
var deflected: bool = false


func _ready() -> void:
	# No grupo dos projéteis: a arena limpa ao reiniciar e o desvio conta Hype.
	add_to_group("enemy_projectiles")
	add_to_group("boss_hazards")
	var shape := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 7:
		points.append(Vector2.from_angle(TAU * i / 7.0) * radius * (1.0 if i % 2 == 0 else 0.75))
	shape.polygon = points
	shape.color = color
	add_child(shape)


## Chamado pela katana (e pelos poderes) no lugar de destruir.
func deflect() -> void:
	if deflected:
		return
	deflected = true
	lifetime = 3.0
	remove_from_group("enemy_projectiles")
	(get_child(0) as Polygon2D).color = deflected_color


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if deflected:
		if not is_instance_valid(target) or not target.is_active():
			queue_free()
			return
		direction = (target.global_position - global_position).normalized()
	rotation += delta * (14.0 if deflected else 3.0)
	var to := global_position + direction * (return_speed if deflected else speed) * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, to, 1)
	# Devolvida, passa pelos pilares para não se perder.
	var wall := {} if deflected else get_world_2d().direct_space_state.intersect_ray(query)
	if lifetime <= 0.0 or not wall.is_empty():
		queue_free()
		return
	global_position = to
	if deflected:
		if global_position.distance_to(target.global_position) <= target.radius + radius:
			target.damage_direct(damage, direction)
			Effects.burst(get_parent(), global_position, deflected_color, 10, 100.0)
			queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.distance_to(global_position) <= radius + 5.0:
		if player.take_hit(global_position - direction * 8.0):
			queue_free()
