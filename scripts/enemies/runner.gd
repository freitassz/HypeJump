extends Enemy
## Corredor: cerca pelos lados, mira onde o player vai estar, avisa piscando e investe.

enum Mode { CHASE, WINDUP, CHARGE, REST }

@export var chase_speed: float = 75.0
## Distância em que prepara a investida.
@export var charge_range: float = 70.0
@export var windup_time: float = 0.5
@export var charge_speed: float = 220.0
@export var charge_time: float = 0.38
@export var rest_time: float = 0.6

@export_group("IA")
## Quanto abre para o lado ao se aproximar.
@export var flank_distance: float = 45.0
## Antecipação do movimento do player ao mirar a investida (segundos; 0 mira nele).
@export var charge_lead: float = 0.25
## No fim do aviso a mira trava, para dar tempo de desviar.
@export var aim_lock_time: float = 0.18

var mode: Mode = Mode.CHASE

var _mode_left: float = 0.0
var _charge_direction: Vector2 = Vector2.RIGHT
## Lado pelo qual cerca (1 ou -1).
var _side: float = 1.0


func _ready() -> void:
	super()
	_side = 1.0 if randf() < 0.5 else -1.0


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	match mode:
		Mode.CHASE:
			if offset.length() <= charge_range and has_clear_path(player.global_position):
				_charge_direction = offset.normalized()
				_set_mode(Mode.WINDUP, windup_time)
			elif offset.length() <= detection_range:
				_approach(offset)
			else:
				walk(Vector2.ZERO)
		Mode.WINDUP:
			walk(Vector2.ZERO)
			if _mode_left > aim_lock_time:
				var aim := predict_player(charge_lead) - global_position
				if aim != Vector2.ZERO:
					_charge_direction = aim.normalized()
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
				# Troca de lado de vez em quando, para não ficar previsível.
				if randf() < 0.5:
					_side = -_side
				_set_mode(Mode.CHASE, 0.0)


## Vai na direção do player abrindo para um lado; quanto mais perto, mais direto.
func _approach(offset: Vector2) -> void:
	var spread := clampf((offset.length() - charge_range) / 80.0, 0.0, 1.0)
	var target := predict_player(0.3) + offset.normalized().orthogonal() * _side * flank_distance * spread
	var wanted := (target - global_position).normalized() + separation() * 1.5
	var direction := steer(wanted)
	if direction == Vector2.ZERO:
		_side = -_side
	walk(direction * chase_speed)


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.CHARGE


## Agachado antes da investida: é o aviso. A investida em si é ele correndo.
func pose() -> String:
	return "pre_dash" if mode == Mode.WINDUP else ""


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


func _on_interrupted() -> void:
	_set_mode(Mode.CHASE, 0.0)


func _current_color() -> Color:
	if mode == Mode.WINDUP and fmod(_mode_left, 0.14) > 0.07:
		return warn_color
	return _body_color
