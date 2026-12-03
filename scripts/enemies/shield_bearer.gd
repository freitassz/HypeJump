extends Enemy
## Golem de defesa: persegue o player e dá um encontrão. A cada `defend_interval` segundos
## ele PARA e fica invulnerável por `defend_time` segundos (pose de defesa); depois volta.
## Não há mais escudo direcional: só vale bater fora da janela de defesa.
## (O arquivo e a cena continuam `shield*` para não quebrar as fases que o usam.)

enum Mode { APPROACH, WINDUP, BASH, REST, DEFEND }

@export var move_speed: float = 42.0
@export var bash_range: float = 40.0
@export var windup_time: float = 0.45
@export var bash_speed: float = 170.0
@export var bash_time: float = 0.22
## Tempo exposto depois do encontrão.
@export var rest_time: float = 0.6

@export_group("Defesa")
## Tempo entre o fim de uma defesa e o começo da próxima (a próxima espera acabar o golpe em andamento).
@export var defend_interval: float = 2.0
## Quanto tempo fica parado e invulnerável.
@export var defend_time: float = 1.5
@export var block_color: Color = Color(0.85, 0.95, 1.0)

var mode: Mode = Mode.APPROACH

var _mode_left: float = 0.0
var _bash_direction: Vector2 = Vector2.RIGHT
var _defend_wait: float = 0.0
var _block_flash: float = 0.0


func _ready() -> void:
	super()
	# Golems do mesmo grupo não defendem todos juntos.
	_defend_wait = randf_range(defend_interval * 0.4, defend_interval)


## Invulnerável (e parado) durante a defesa.
func is_guarding() -> bool:
	return is_alive() and mode == Mode.DEFEND


func take_hit(damage: int, push: Vector2) -> bool:
	if is_guarding():
		_block_flash = 0.12
		var away := -push.normalized() if push != Vector2.ZERO else Vector2.UP
		Effects.burst(get_parent(), global_position + away * (radius + 2.0), block_color,
				6, 80.0, away, 50.0, 0.2)
		return false
	return super(damage, push)


func pose() -> String:
	return "defend" if mode == Mode.DEFEND else ""


func _physics_process(delta: float) -> void:
	super(delta)
	_block_flash = maxf(_block_flash - delta, 0.0)


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	# O relógio da defesa corre em qualquer modo; ela só começa entre um golpe e outro.
	if mode != Mode.DEFEND:
		_defend_wait -= delta
	match mode:
		Mode.APPROACH:
			if offset.length() > detection_range:
				walk(Vector2.ZERO)
				return
			if _defend_wait <= 0.0:
				_start_defend()
			elif offset.length() <= bash_range:
				_bash_direction = offset.normalized()
				_set_mode(Mode.WINDUP, windup_time)
			else:
				var direction := steer(offset.normalized() + separation() * 1.5)
				walk(direction * move_speed if offset.length() > radius + 8.0 else Vector2.ZERO)
		Mode.WINDUP:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_set_mode(Mode.BASH, bash_time)
		Mode.BASH:
			walk(_bash_direction * bash_speed)
			if offset.length() <= radius + 7.0:
				player.take_hit(global_position)
			if _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time)
		Mode.REST:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				if _defend_wait <= 0.0:
					_start_defend()
				else:
					_set_mode(Mode.APPROACH, 0.0)
		Mode.DEFEND:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_defend_wait = defend_interval
				_set_mode(Mode.APPROACH, 0.0)
				Effects.burst(get_parent(), global_position, block_color, 5, 50.0, Vector2.ZERO, 180.0, 0.25)


func _start_defend() -> void:
	_set_mode(Mode.DEFEND, defend_time)
	Effects.burst(get_parent(), global_position, block_color, 8, 60.0, Vector2.ZERO, 180.0, 0.25)


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.BASH


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


func _on_interrupted() -> void:
	_set_mode(Mode.APPROACH, 0.0)


func _current_color() -> Color:
	if _block_flash > 0.0:
		return block_color
	if mode == Mode.WINDUP and fmod(_mode_left, 0.14) > 0.07:
		return warn_color
	return _body_color
