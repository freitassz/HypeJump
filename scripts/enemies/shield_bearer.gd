extends Enemy
## Escudo: defende o que vem de frente e vira devagar. Dá um encontrão e fica exposto.
## Vence-se pelas costas, lançando para o alto ou logo depois do encontrão.

enum Mode { APPROACH, WINDUP, BASH, REST }

@export var move_speed: float = 42.0
## Rapidez com que vira para o player (radianos por segundo).
@export var turn_speed: float = 2.4
## Meio-ângulo defendido pelo escudo (graus).
@export var guard_degrees: float = 70.0
@export var bash_range: float = 40.0
@export var windup_time: float = 0.45
@export var bash_speed: float = 170.0
@export var bash_time: float = 0.22
## Tempo com o escudo baixo depois do encontrão.
@export var rest_time: float = 0.9
@export var block_color: Color = Color(0.85, 0.95, 1.0)

var mode: Mode = Mode.APPROACH
var facing: Vector2 = Vector2.LEFT

var _mode_left: float = 0.0
var _block_flash: float = 0.0
## Golpes que levantam passam por cima do escudo.
var _lifting: bool = false

@onready var _shield: Polygon2D = $Visual/Shield
@onready var _shield_color: Color = _shield.color


## Se o escudo está de pé.
func is_guarding() -> bool:
	return is_alive() and _stun_left <= 0.0 and not is_airborne() and mode != Mode.REST


func take_hit(damage: int, push: Vector2) -> bool:
	# `push` aponta de quem bateu para o inimigo: de frente, é contra `facing`.
	if not _lifting and is_guarding() and push != Vector2.ZERO \
			and absf((-push).angle_to(facing)) <= deg_to_rad(guard_degrees):
		_block_flash = 0.12
		Effects.burst(get_parent(), global_position + facing * (radius + 2.0), block_color,
				6, 80.0, facing, 50.0, 0.2)
		return false
	return super(damage, push)


func launch(damage: int, push: Vector2) -> bool:
	_lifting = true
	var hit := super(damage, push)
	_lifting = false
	return hit


func _physics_process(delta: float) -> void:
	super(delta)
	_block_flash = maxf(_block_flash - delta, 0.0)
	_shield.rotation = facing.angle()
	var color := Color.WHITE if _block_flash > 0.0 else _shield_color
	# Escudo apagado = pode bater.
	color.a = 1.0 if is_guarding() else 0.25
	_shield.color = color


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	match mode:
		Mode.APPROACH:
			if offset.length() > detection_range:
				walk(Vector2.ZERO)
				return
			_turn_toward(offset, delta)
			var facing_player := absf(facing.angle_to(offset)) < 0.4
			if offset.length() <= bash_range and facing_player:
				_set_mode(Mode.WINDUP, windup_time)
			else:
				var direction := steer(offset.normalized() + separation() * 1.5)
				walk(direction * move_speed if offset.length() > radius + 8.0 else Vector2.ZERO)
		Mode.WINDUP:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_set_mode(Mode.BASH, bash_time)
		Mode.BASH:
			walk(facing * bash_speed)
			if offset.length() <= radius + 7.0:
				player.take_hit(global_position)
			if _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time)
		Mode.REST:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_set_mode(Mode.APPROACH, 0.0)


func _turn_toward(offset: Vector2, delta: float) -> void:
	var angle := facing.angle_to(offset)
	facing = facing.rotated(clampf(angle, -turn_speed * delta, turn_speed * delta))


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.BASH


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


func _on_interrupted() -> void:
	_set_mode(Mode.APPROACH, 0.0)


func _current_color() -> Color:
	if mode == Mode.WINDUP and fmod(_mode_left, 0.14) > 0.07:
		return Color(1.0, 0.95, 0.5)
	return _body_color
