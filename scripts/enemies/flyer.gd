extends Enemy
## Voador: rodeia no alto (inclusive sobre buracos), marca o alvo e mergulha.
## Depois do mergulho pousa um instante; no chão, dá para jogá-lo num buraco.

enum Mode { HOVER, WINDUP, DIVE, REST }

@export var fly_speed: float = 85.0
@export var hover_height: float = 14.0
## Distância em que rodeia o player.
@export var orbit_radius: float = 75.0
@export var orbit_speed: float = 1.4
## Tempo rodeando antes de cada mergulho (mínimo e máximo).
@export var hover_min: float = 1.2
@export var hover_max: float = 2.4
@export var windup_time: float = 0.45
@export var dive_speed: float = 230.0
## Antecipação do movimento do player ao mirar o mergulho (segundos).
@export var dive_lead: float = 0.3
## Quanto passa do ponto marcado.
@export var dive_overshoot: float = 30.0
@export var rest_time: float = 0.7
@export var mark_color: Color = Color(1.0, 0.45, 0.3, 0.8)

var mode: Mode = Mode.HOVER

var _mode_left: float = 1.5
var _orbit_angle: float = 0.0
var _dive_direction: Vector2 = Vector2.RIGHT
var _mark: Line2D


func _ready() -> void:
	super()
	_orbit_angle = randf() * TAU
	_make_mark()


func is_flying() -> bool:
	return mode != Mode.REST


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.DIVE


func _rest_height() -> float:
	match mode:
		Mode.DIVE:
			return 2.0
		Mode.REST:
			return 0.0
	return hover_height


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	match mode:
		Mode.HOVER:
			if offset.length() > detection_range:
				_fly(Vector2.ZERO)
				return
			_orbit_angle += orbit_speed * delta
			var spot := player.global_position + Vector2.from_angle(_orbit_angle) * orbit_radius
			var wanted := (spot - global_position).limit_length(20.0) / 20.0
			_fly((wanted + separation() * 1.5) * fly_speed)
			# Contra uma parede, passa a rodear no outro sentido.
			if get_slide_collision_count() > 0:
				orbit_speed = -orbit_speed
			if _mode_left <= 0.0 and has_line_of_sight(player.global_position):
				_aim_dive()
		Mode.WINDUP:
			_fly(Vector2.ZERO)
			if _mode_left <= 0.0:
				_mark.visible = false
				var distance := global_position.distance_to(_mark.global_position) + dive_overshoot
				_set_mode(Mode.DIVE, distance / maxf(dive_speed, 1.0))
		Mode.DIVE:
			_fly(_dive_direction * dive_speed)
			if offset.length() <= radius + 6.0:
				player.take_hit(global_position)
			if _mode_left <= 0.0 or get_slide_collision_count() > 0:
				# Não pousa sobre um buraco: segue voando.
				if is_over_hole(global_position):
					_hover_again()
				else:
					_set_mode(Mode.REST, rest_time)
		Mode.REST:
			walk(Vector2.ZERO)
			if _mode_left <= 0.0:
				_hover_again()


## Movimento no ar: buracos não atrapalham.
func _fly(motion: Vector2) -> void:
	velocity = motion
	move_and_slide()


## Marca no chão o ponto do mergulho; a mira trava aqui.
func _aim_dive() -> void:
	var target := predict_player(dive_lead)
	_dive_direction = (target - global_position).normalized()
	_mark.global_position = target
	_mark.visible = true
	_set_mode(Mode.WINDUP, windup_time)


func _hover_again() -> void:
	_set_mode(Mode.HOVER, randf_range(hover_min, hover_max))
	var player := get_player()
	if player:
		# Continua o giro de onde está, sem dar a volta inteira.
		_orbit_angle = (global_position - player.global_position).angle()


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


## Golpeado no ar, cancela o ataque e continua voando; pousado, continua no chão.
func _on_interrupted() -> void:
	if _mark:
		_mark.visible = false
	if mode != Mode.REST or not is_alive():
		_set_mode(Mode.HOVER, randf_range(hover_min, hover_max))


func _die(fell: bool = false) -> void:
	super(fell)
	_mark.visible = false


func _revive() -> void:
	mode = Mode.HOVER
	super()


func _make_mark() -> void:
	_mark = Line2D.new()
	_mark.width = 1.0
	_mark.default_color = mark_color
	_mark.closed = true
	for i in 12:
		var point := Vector2.from_angle(TAU * i / 12.0) * 7.0
		_mark.add_point(Vector2(point.x, point.y * 0.6))
	# Fica parada no chão enquanto o corpo se move.
	_mark.top_level = true
	_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark.visible = false
	add_child(_mark)


func _current_color() -> Color:
	if mode == Mode.WINDUP and fmod(_mode_left, 0.14) > 0.07:
		return Color(1.0, 0.95, 0.5)
	return _body_color
