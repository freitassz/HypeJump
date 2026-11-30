extends Enemy
## Atirador: mantém distância, avisa piscando e dispara um projétil lento.

@export var move_speed: float = 45.0
@export var near_distance: float = 90.0
@export var far_distance: float = 140.0
@export var shot_interval: float = 1.8
@export var windup_time: float = 0.4
@export var shot_speed: float = 90.0

var _shot_left: float = 1.0


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	if offset.length() > detection_range:
		walk(Vector2.ZERO)
		return
	_shot_left -= delta
	if _shot_left <= windup_time:
		walk(Vector2.ZERO)
	elif offset.length() < near_distance:
		walk(-offset.normalized() * move_speed)
	elif offset.length() > far_distance:
		walk(offset.normalized() * move_speed)
	else:
		walk(Vector2.ZERO)
	if _shot_left <= 0.0:
		_shoot(offset.normalized())
		_shot_left = shot_interval


func _shoot(direction: Vector2) -> void:
	var shot := EnemyShot.new()
	shot.direction = direction
	shot.speed = shot_speed
	get_parent().add_child(shot)
	shot.global_position = global_position + direction * (radius + 3.0)
	shot.reset_physics_interpolation()


func _on_interrupted() -> void:
	_shot_left = maxf(_shot_left, windup_time + 0.4)


func _current_color() -> Color:
	if _shot_left <= windup_time and fmod(_shot_left, 0.14) > 0.07:
		return Color(1.0, 0.95, 0.5)
	return _body_color
