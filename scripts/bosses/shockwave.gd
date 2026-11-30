class_name Shockwave
extends Node2D
## Onda no chão que se abre em anel. Só pega quem está no chão: pule ou passe de dash.

var speed: float = 130.0
var max_radius: float = 90.0
var width: float = 4.0
var color: Color = Color(1.0, 0.75, 0.4)

var _radius: float = 8.0
var _done: bool = false


func _ready() -> void:
	add_to_group("boss_hazards")


func _physics_process(delta: float) -> void:
	_radius += speed * delta
	if _radius >= max_radius:
		queue_free()
		return
	modulate.a = clampf((max_radius - _radius) / 30.0, 0.0, 1.0)
	queue_redraw()
	var player := get_tree().get_first_node_in_group("player") as Player
	if _done or player == null or player.state != Player.State.GROUND:
		return
	if absf(player.global_position.distance_to(global_position) - _radius) <= width + 3.0:
		_done = player.take_hit(global_position)


func _draw() -> void:
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, color, width)
