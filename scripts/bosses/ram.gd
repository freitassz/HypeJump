extends Boss
## Carneiro (boss da Planície): investe em linha reta e fica atordoado ao bater na parede.
## Só leva dano atordoado. De perto, dá um pisão que solta um anel de projéteis.
## Com metade da vida: investe duas vezes seguidas, mais rápido, e a batida também solta tiros.

enum Mode { STALK, WINDUP, CHARGE, STUNNED, REST, STOMP }

@export var stalk_speed: float = 38.0
## Tempo andando antes do próximo ataque.
@export var stalk_time: float = 0.9

@export_group("Investida")
@export var windup_time: float = 0.75
## Aviso antes da segunda investida seguida.
@export var chain_windup_time: float = 0.5
## No fim do aviso a mira trava, para dar tempo de desviar.
@export var aim_lock_time: float = 0.28
@export var aim_lead: float = 0.2
@export var charge_speed: float = 250.0
## Sem bater em nada neste tempo, ele para sozinho (sem atordoar).
@export var max_charge_time: float = 2.0
@export var stun_duration: float = 2.4
@export var rest_time: float = 0.5

@export_group("Pisão")
## A cada tantas investidas vem um pisão.
@export var stomp_every: int = 3
## Player mais perto que isto na hora de atacar provoca o pisão.
@export var stomp_range: float = 40.0
@export var stomp_windup: float = 0.6
@export var stomp_height: float = 16.0
@export var stomp_shots: int = 12
@export var shot_speed: float = 80.0

@export_group("Fúria")
@export var enraged_speed: float = 1.2
@export var enraged_stun: float = 1.9
@export var enraged_charges: int = 2
@export var crash_shots: int = 8
@export var enraged_color: Color = Color(0.95, 0.45, 0.2)

@export var telegraph_color: Color = Color(1.0, 0.45, 0.3, 0.45)

var mode: Mode = Mode.STALK

var _mode_left: float = 1.0
var _charge_direction: Vector2 = Vector2.LEFT
var _charges_left: int = 0
var _charges_since_stomp: int = 0
var _telegraph: Line2D
var _stars: Node2D

@onready var _horns: Node2D = $Visual/Horns


func _ready() -> void:
	super()
	_make_telegraph()
	_make_stars()


func is_vulnerable() -> bool:
	return mode == Mode.STUNNED


func is_dangerous() -> bool:
	return is_alive() and mode == Mode.CHARGE


func _rest_height() -> float:
	if mode != Mode.STOMP:
		return 0.0
	return sin(clampf(1.0 - _mode_left / stomp_windup, 0.0, 1.0) * PI) * stomp_height


func _physics_process(delta: float) -> void:
	super(delta)
	_stars.visible = is_alive() and mode == Mode.STUNNED
	_stars.rotation += delta * 5.0
	if mode == Mode.CHARGE or mode == Mode.WINDUP:
		_horns.rotation = _charge_direction.angle()


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	_mode_left -= delta
	match mode:
		Mode.STALK:
			_horns.rotation = offset.angle()
			var direction := steer(offset.normalized(), 22.0)
			walk(direction * stalk_speed if offset.length() > radius + 14.0 else Vector2.ZERO)
			if _mode_left <= 0.0:
				_choose_attack(offset.length())
		Mode.WINDUP:
			velocity = Vector2.ZERO
			if _mode_left > aim_lock_time:
				var aim := predict_player(aim_lead) - global_position
				if aim != Vector2.ZERO:
					_charge_direction = aim.normalized()
			_update_telegraph()
			if _mode_left <= 0.0:
				_telegraph.visible = false
				_set_mode(Mode.CHARGE, max_charge_time)
		Mode.CHARGE:
			velocity = _charge_direction * charge_speed * (enraged_speed if is_enraged() else 1.0)
			move_and_slide()
			if offset.length() <= radius + 6.0:
				player.take_hit(global_position)
			if _hit_wall_head_on():
				_crash()
			elif _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time)
		Mode.STUNNED:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time)
		Mode.REST:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_set_mode(Mode.STALK, stalk_time)
		Mode.STOMP:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_ring(stomp_shots)
				_shake(0.7)
				_set_mode(Mode.REST, rest_time)


func _choose_attack(distance: float) -> void:
	var close := distance <= stomp_range and _charges_since_stomp > 0
	if close or _charges_since_stomp >= stomp_every:
		_charges_since_stomp = 0
		_set_mode(Mode.STOMP, stomp_windup)
		return
	_charges_since_stomp += 1
	_charges_left = enraged_charges if is_enraged() else 1
	_set_mode(Mode.WINDUP, windup_time)


## Batida de frente: raspar na parede em ângulo raso só desliza.
func _hit_wall_head_on() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().dot(_charge_direction) < -0.55:
			return true
	return false


func _crash() -> void:
	_shake(0.9)
	Effects.burst(get_parent(), global_position + _charge_direction * radius,
			Color(0.85, 0.85, 0.95), 18, 110.0, -_charge_direction, 80.0, 0.35, 2.0)
	_charges_left -= 1
	if _charges_left > 0:
		# Investida encadeada: ricocheteia sem atordoar.
		_charge_direction = -_charge_direction
		_set_mode(Mode.WINDUP, chain_windup_time)
		return
	velocity = Vector2.ZERO
	if is_enraged():
		_ring(crash_shots)
	_set_mode(Mode.STUNNED, enraged_stun if is_enraged() else stun_duration)


func _ring(amount: int) -> void:
	var start := randf() * TAU
	for i in amount:
		var shot := EnemyShot.new()
		shot.direction = Vector2.from_angle(start + TAU * i / amount)
		shot.speed = shot_speed
		get_parent().add_child(shot)
		shot.global_position = global_position + shot.direction * (radius + 3.0)
		shot.reset_physics_interpolation()


func _shake(amount: float) -> void:
	var player := get_player()
	var camera := player.get_node_or_null("Camera2D") as GameCamera if player else null
	if camera:
		camera.shake(amount)


## Linha no chão mostrando para onde vai a investida, até a primeira parede.
func _update_telegraph() -> void:
	var end := global_position + _charge_direction * 600.0
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		end = wall.position
	_telegraph.points = PackedVector2Array([global_position, end])
	# Mira travada: a linha fica cheia.
	_telegraph.modulate.a = 1.0 if _mode_left <= aim_lock_time else 0.55
	_telegraph.visible = true


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


## Chamado ao reiniciar a arena.
func _on_interrupted() -> void:
	_charges_since_stomp = 0
	_charges_left = 0
	if _telegraph:
		_telegraph.visible = false
	_set_mode(Mode.STALK, stalk_time)


func _die(fell: bool = false) -> void:
	super(fell)
	_telegraph.visible = false
	_stars.visible = false


func _current_color() -> Color:
	if (mode == Mode.WINDUP or mode == Mode.STOMP) and fmod(_mode_left, 0.14) > 0.07:
		return Color(1.0, 0.95, 0.5)
	var color := enraged_color if is_enraged() else _body_color
	# Claro quando dá para bater.
	return color.lightened(0.35) if mode == Mode.STUNNED else color


func _make_telegraph() -> void:
	_telegraph = Line2D.new()
	_telegraph.width = 3.0
	_telegraph.default_color = telegraph_color
	_telegraph.top_level = true
	_telegraph.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_telegraph.visible = false
	add_child(_telegraph)
	# Desenhada antes do corpo, para ficar por baixo dele.
	move_child(_telegraph, 0)


## Estrelinhas girando sobre a cabeça enquanto está atordoado.
func _make_stars() -> void:
	_stars = Node2D.new()
	_stars.position = Vector2(0, -radius - 8.0)
	for i in 3:
		var star := Polygon2D.new()
		star.polygon = PackedVector2Array([Vector2(0, -2.5), Vector2(2.5, 0), Vector2(0, 2.5), Vector2(-2.5, 0)])
		star.color = Color(1.0, 0.9, 0.35)
		star.position = Vector2.from_angle(TAU * i / 3.0) * 9.0
		_stars.add_child(star)
	_stars.visible = false
	$Visual.add_child(_stars)
