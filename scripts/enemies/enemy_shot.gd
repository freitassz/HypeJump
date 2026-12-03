class_name EnemyShot
extends Node2D
## Projétil inimigo: lento e visível. Some em paredes ou com a katana.

var direction: Vector2 = Vector2.LEFT
var speed: float = 90.0
var lifetime: float = 3.0
var radius: float = 3.0

const FIREBALL := preload("res://assets/sprites/enemies/fireball.png")


func _ready() -> void:
	add_to_group("enemy_projectiles")
	# Bola de fogo desenhada pelo autor (6x6); o círculo de colisão continua o mesmo.
	var ball := Sprite2D.new()
	ball.texture = FIREBALL
	ball.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ball)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	var to := global_position + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, to, 1)
	if lifetime <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	global_position = to
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.distance_to(global_position) <= radius + 5.0:
		# Dash e pulo alto fazem o tiro passar direto.
		if player.take_hit(global_position - direction * 8.0):
			queue_free()
