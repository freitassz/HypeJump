extends Enemy
## Corredor: persegue, avisa piscando e investe em linha reta.

enum Mode { CHASE, WINDUP, CHARGE, REST }

@export var chase_speed: float = 70.0
## Distância em que prepara a investida.
@export var charge_range: float = 60.0
@export var windup_time: float = 0.5
@export var charge_speed: float = 220.0
@export var charge_time: float = 0.35
@export var rest_time: float = 0.6

var mode: Mode = Mode.CHASE

var _mode_left: float = 0.0
var _charge_direction: Vector2 = Vector2.RIGHT


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	match mode:
		Mode.CHASE:
			if offset.length() <= charge_range:
				_charge_direction = offset.normalized()
				_set_mode(Mode.WINDUP, windup_time)
			elif offset.length() <= detection_range:
				walk(offset.normalized() * chase_speed)
			else:
				walk(Vector2.ZERO)
		Mode.WINDUP:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_set_mode(Mode.CHARGE, charge_time)
		Mode.CHARGE:
			walk(_charge_direction * charge_speed)
			# Só machuca durante a investida.
			if offset.length() <= radius + 6.0:
				player.take_hit(global_position)
			if _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time)
		Mode.REST:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_set_mode(Mode.CHASE, 0.0)


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.CHARGE


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


func _on_interrupted() -> void:
	_set_mode(Mode.CHASE, 0.0)


func _current_color() -> Color:
	if mode == Mode.WINDUP and fmod(_mode_left, 0.14) > 0.07:
		return Color(1.0, 0.95, 0.5)
	return _body_color
