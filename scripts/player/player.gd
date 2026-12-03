class_name Player
extends CharacterBody2D
## Movimento top-down com momentum, dash, pulo duplo, hop com altura falsa e wall jump.

signal fell
signal respawned
signal dash_started
## Começou um pulo (do chão, extra ou de parede).
signal jumped
## Tocou o chão depois de um pulo de verdade (não conta o fim de um dash no chão).
signal landed
signal damaged(health: int)
## A vida zerou (antes de voltar ao checkpoint).
signal died
## O Hyper Jump caiu no chão neste ponto.
signal super_landed(at: Vector2)

enum State { GROUND, AIR, DASH, WALL, FALL, SUPER }

const HOLE_MASK: int = 1 << 5

const TRAIL_SHADER := preload("res://resources/sprite_flash.gdshader")

@export_group("Corrida")
@export var max_speed: float = 140.0
## Tempo para sair do zero até `max_speed`.
@export var accel_time: float = 0.1
## Perda de velocidade ao soltar a direção (px/s²). Menor = desliza mais.
@export var coast_friction: float = 600.0
## Perda do embalo acima de `max_speed` enquanto segura a direção (px/s²).
## Era 60 (levava ~1,7 s para voltar de um dash à corrida normal); 380 leva ~0,15 s no chão.
## No ar vale `air_drag` disso, então o embalo do pulo depois do dash continua.
@export var momentum_decay: float = 380.0
## Rapidez com que o embalo vira para a nova direção (radianos/s).
@export var turn_rate: float = 10.0
## Desaceleração ao apontar para o lado oposto com embalo (px/s²).
@export var reverse_decel: float = 900.0
@export var brake_decel: float = 1600.0
@export var max_momentum: float = 400.0

@export_group("Dash")
## Velocidade do dash (320 px/s x 0,15 s = 48 px).
@export var dash_speed: float = 320.0
@export var dash_duration: float = 0.15
## Recarga contada depois que o dash termina.
@export var dash_cooldown: float = 0.25
## Velocidade mínima mantida ao sair do dash (era 240).
@export var dash_exit_speed: float = 200.0
## Velocidade mínima ao pular durante ou logo depois de um dash.
@export var dash_jump_speed: float = 300.0
## Tempo após o dash em que o pulo ainda recebe esse embalo.
@export var dash_jump_window: float = 0.15
## Tempo para reagir quando o dash termina sobre um buraco.
@export var dash_end_grace: float = 0.15

@export_group("Pulo")
@export var jump_duration: float = 0.35
## Ritmo da descida (1 = igual à subida, menor = cai mais devagar).
@export_range(0.1, 1.0) var jump_fall_rate: float = 0.85
## Altura apenas visual.
@export var jump_height: float = 12.0
@export_range(0.0, 1.0) var air_control: float = 0.7
## Fração das perdas de velocidade que vale no ar.
@export_range(0.0, 1.0) var air_drag: float = 0.3
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.12
## Pulos extras no ar; recarregam no chão ou na parede.
@export var max_air_jumps: int = 1

@export_group("Parede")
## Tempo máximo grudado (parado + deslizando).
@export var wall_grab_time: float = 1.5
## Tempo parado antes de começar a deslizar.
@export var wall_slide_delay: float = 0.15
## Velocidade do deslize para baixo (px/s).
@export var wall_slide_speed: float = 25.0
## Tempo no ar para reagir depois que a parede solta.
@export var wall_release_time: float = 0.15
## Velocidade mínima contra a parede para grudar.
@export var wall_grab_min_speed: float = 60.0
## Quão de frente é preciso bater para grudar (0,9 = até uns 25 graus).
## Ângulos mais abertos só escorregam pela parede.
@export_range(0.0, 1.0) var wall_grab_alignment: float = 0.9
## Ritmo da descida do pulo encostado numa parede (1 = normal, menor = mais lento).
@export_range(0.1, 1.0) var wall_slip_fall_rate: float = 0.35
@export var wall_jump_speed: float = 220.0
## Tempo no ar que resta depois de um dash saindo da parede.
@export var wall_dash_air_time: float = 0.15

@export_group("Cores de estado")
@export var wall_color: Color = Color(1.0, 0.85, 0.3)
@export var dash_color: Color = Color.WHITE
## Sem o dash aéreo.
@export var spent_color: Color = Color(0.45, 0.65, 1.0)
## Cor do rastro; transparente usa a cor do corpo.
@export var trail_color: Color = Color(0, 0, 0, 0)

@export_group("Rastro")
## Distância entre as cópias (o corpo tem 12 px).
@export var trail_spacing: float = 18.0
## Tempo até cada cópia sumir.
@export var trail_lifetime: float = 0.3
@export_range(0.0, 1.0) var trail_alpha: float = 0.5
## Quanto a cópia é pintada na cor do rastro (0 = sprite normal, 1 = silhueta).
@export_range(0.0, 1.0) var trail_tint: float = 0.75
## Tamanho final da cópia ao sumir (1 = não encolhe).
@export_range(0.2, 1.0) var trail_shrink: float = 0.7
## Abaixo dessa velocidade não há rastro.
@export var trail_min_speed: float = 100.0

@export_group("Vida")
@export var max_health: int = 3
## Tempo invencível depois de levar dano.
@export var hurt_invincibility: float = 1.0
@export var hurt_knockback: float = 180.0
## Pulando acima dessa altura, golpes e projéteis passam por baixo.
@export var jump_dodge_height: float = 6.0

@export_group("Hyper Jump")
## Altura do salto (a tela tem 180 px de altura).
@export var super_height: float = 70.0
@export var super_rise_time: float = 0.2
## Tempo máximo no alto antes de cair sozinho (conta desde o salto).
@export var super_hang_time: float = 0.6
@export var super_fall_time: float = 0.12
## Rapidez com que o corpo segue a mira lá em cima.
@export var super_steer: float = 8.0
## Quanto o corpo cresce no ponto mais alto (perspectiva).
@export var super_grow: float = 0.4

@export_group("Buraco")
@export var fall_time: float = 0.3
## Perda do embalo enquanto cai (px/s²).
@export var fall_friction: float = 400.0
## Distância mínima de um buraco para salvar o ponto de retorno.
@export var safe_ground_margin: float = 10.0

var state: State = State.GROUND
var facing: Vector2 = Vector2.RIGHT
var safe_position: Vector2
var can_air_dash: bool = true
var air_jumps_left: int = 0
var health: int = 0

var _spawn_position: Vector2
## Fração da velocidade máxima no chão atual (menor que 1 sobre espinhos).
var _ground_speed_factor: float = 1.0
var _invincible_left: float = 0.0

var _air_left: float = 0.0
var _dash_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _dash_entry_speed: float = 0.0
var _dash_in_air: bool = false
var _coyote_left: float = 0.0
var _buffer_left: float = 0.0
var _wall_normal: Vector2 = Vector2.ZERO
var _wall_left: float = 0.0
var _wall_speed: float = 0.0
## Paredes já encostadas quando o pulo começou: nelas só se escorrega.
var _jump_walls: Array[Vector2] = []
## Última parede que recarregou dash e pulo neste tempo no ar.
var _refill_normal: Vector2 = Vector2.ZERO
## Parede de onde o tempo de agarre acabou; não gruda de novo nela só andando no ar.
var _released_normal: Vector2 = Vector2.ZERO
var _fall_left: float = 0.0
var _height: float = 0.0
var _boost_left: float = 0.0
## Só um pulo de verdade levanta o corpo; os outros momentos no ar ficam baixos.
var _jumping: bool = false
## Altura de onde a queda recomeça após um dash no ar (-1 = arco normal do pulo).
var _drop_height: float = -1.0
var _trail_anchor: Vector2
## Ponto onde o Hyper Jump vai cair (controlado pelo Combat).
var super_target: Vector2
var _super_time: float = 0.0
var _super_dropping: bool = false
var _super_drop_left: float = 0.0
var _super_drop_height: float = 0.0
var _super_momentum: Vector2 = Vector2.ZERO

@onready var _visual: Node2D = $Visual
@onready var _body: Polygon2D = $Visual/Body
@onready var _sprite: Sprite2D = $Visual/Body/Sprite
@onready var _shadow: Polygon2D = $Shadow
@onready var _body_color: Color = _body.color
@onready var _combat: Node = get_node_or_null("Combat")


func _ready() -> void:
	add_to_group("player")
	health = max_health
	_spawn_position = global_position
	safe_position = global_position
	_coyote_left = coyote_time
	air_jumps_left = max_air_jumps
	_trail_anchor = global_position


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO:
		facing = input.normalized()

	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_boost_left = maxf(_boost_left - delta, 0.0)
	_invincible_left = maxf(_invincible_left - delta, 0.0)
	# Pisca enquanto está invencível.
	_visual.modulate.a = 0.35 if fmod(_invincible_left, 0.16) > 0.08 else 1.0
	if Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer_time
	elif not _jump_blocked():
		_buffer_left = maxf(_buffer_left - delta, 0.0)

	match state:
		State.GROUND:
			_process_ground(input, delta)
		State.AIR:
			_process_air(input, delta)
		State.DASH:
			_process_dash(input, delta)
		State.WALL:
			_process_wall(input, delta)
		State.FALL:
			_process_fall(delta)
		State.SUPER:
			_process_super(delta)

	_update_visual(delta)
	_update_trail()


func _process_ground(input: Vector2, delta: float) -> void:
	var spikes := get_spikes_at(global_position)
	_ground_speed_factor = spikes.speed_factor if spikes else 1.0
	# Sem empurrão: quem pisou continua em cima, lento, até sair.
	if spikes and take_hit(global_position, spikes.damage, false) and state != State.GROUND:
		return
	var over_hole := is_over_hole(global_position)
	if over_hole:
		_coyote_left -= delta
	else:
		_coyote_left = coyote_time
		air_jumps_left = max_air_jumps
		_save_safe_position()

	if _jump_requested() and _coyote_left > 0.0:
		_apply_dash_boost()
		_start_jump()
		_move(input, delta, air_control)
	elif _wants_dash():
		_start_dash(facing, false)
	elif over_hole and _coyote_left <= 0.0:
		_start_fall()
	else:
		_move(input, delta, 1.0)


func _process_air(input: Vector2, delta: float) -> void:
	# O dash aéreo é limitado a um por pulo e não espera a recarga.
	if can_air_dash and Input.is_action_just_pressed("dash"):
		_start_dash(facing, true)
		return

	var walls := _touching_walls()
	if _jump_requested():
		# Apontando para fora de uma parede encostada: wall jump, sem gastar o pulo extra.
		var kick := Vector2.ZERO
		for normal in walls:
			if input.dot(normal) > 0.5:
				kick = normal
		if kick != Vector2.ZERO:
			_wall_normal = kick
			_wall_speed = velocity.length()
			can_air_dash = true
			_wall_jump(input)
		elif air_jumps_left > 0:
			_air_jump(input)

	# Encostado numa parede, a descida do pulo é lenta e escorrega para baixo.
	var rate := 1.0
	if _jumping and _air_left <= jump_duration * 0.5:
		rate = jump_fall_rate
		if not walls.is_empty():
			rate = wall_slip_fall_rate
			move_and_collide(Vector2.DOWN.slide(walls[0]) * wall_slide_speed * delta)
	_air_left -= delta * rate

	var incoming := _move(input, delta, air_control)
	walls = _touching_walls()
	_jump_walls = _jump_walls.filter(func(normal: Vector2) -> bool: return walls.has(normal))
	if _try_wall_grab(incoming):
		return
	for normal in walls:
		if normal != _refill_normal:
			_refill_normal = normal
			can_air_dash = true
			air_jumps_left = max_air_jumps
	if _air_left <= 0.0:
		_land()


func _process_dash(input: Vector2, delta: float) -> void:
	if not _dash_in_air:
		if is_over_hole(global_position):
			_coyote_left -= delta
		else:
			_coyote_left = coyote_time

	# Pulo no meio do dash: do chão (ou coyote time) ou gastando o pulo extra.
	var from_ground := not _dash_in_air and _coyote_left > 0.0
	if _jump_requested() and (from_ground or air_jumps_left > 0):
		velocity = _dash_direction * _dash_exit_velocity()
		_boost_left = dash_jump_window
		if from_ground:
			_apply_dash_boost()
			_start_jump()
		else:
			_air_jump(input)
		move_and_slide()
		return

	# O último passo é proporcional para o dash percorrer sempre a mesma distância.
	var step := minf(delta, _dash_left)
	var speed := maxf(dash_speed, _dash_entry_speed)
	velocity = _dash_direction * speed * (step / delta)
	var incoming := _dash_direction * speed
	move_and_slide()
	_dash_left -= delta
	if _try_wall_grab(incoming):
		return
	if _dash_left <= 0.0001:
		_end_dash()


func _process_wall(input: Vector2, delta: float) -> void:
	_wall_left -= delta
	# O pulo termina de subir antes de começar a escorregar.
	if _jumping:
		_air_left -= delta
		if _air_left <= jump_duration * 0.5:
			_jumping = false
	if _jump_requested():
		_wall_jump(input)
	elif _wants_dash():
		_air_left = wall_dash_air_time
		_start_dash(_away_from_wall(facing), true)
	elif _wall_left <= 0.0:
		_release_wall()
	elif wall_grab_time - _wall_left >= wall_slide_delay:
		# Em faces horizontais não há para onde descer; só a altura diminui.
		velocity = Vector2.DOWN.slide(_wall_normal) * wall_slide_speed
		if velocity == Vector2.ZERO:
			return
		move_and_slide()
		if not test_move(global_transform, -_wall_normal * 2.0):
			_release_wall()


## Solta da parede com um empurrão curto.
func _release_wall() -> void:
	# Mantém o movimento que já existia ao longo da parede.
	velocity += _wall_normal * 40.0
	_air_left = wall_release_time
	_released_normal = _wall_normal
	_wall_speed = 0.0
	state = State.AIR


func _process_fall(delta: float) -> void:
	_fall_left -= delta
	if _fall_left <= 0.0:
		_respawn()
		return
	# O embalo continua durante a queda, sem sair de cima do buraco.
	velocity = velocity.move_toward(Vector2.ZERO, fall_friction * delta)
	var motion := velocity * delta
	if not is_over_hole(global_position + motion):
		if not is_over_hole(global_position + Vector2(motion.x, 0.0)):
			velocity.x = 0.0
		if not is_over_hole(global_position + Vector2(0.0, motion.y)):
			velocity.y = 0.0
		if not is_over_hole(global_position + velocity * delta):
			velocity = Vector2.ZERO
	move_and_slide()


## Aplica aceleração/momentum, move e devolve a velocidade anterior à colisão.
func _move(input: Vector2, delta: float, control: float) -> Vector2:
	var in_air := state == State.AIR
	var drag := air_drag if in_air else 1.0
	var speed := velocity.length()
	var acceleration := max_speed / maxf(accel_time, 0.001)

	if Input.is_action_pressed("brake"):
		velocity = velocity.move_toward(Vector2.ZERO, brake_decel * delta)
	elif input == Vector2.ZERO:
		velocity = velocity.move_toward(Vector2.ZERO, coast_friction * drag * delta)
	elif speed <= max_speed + 0.5:
		velocity = velocity.move_toward(input * max_speed, acceleration * control * delta)
	elif absf(velocity.angle_to(input)) > deg_to_rad(120.0):
		velocity = velocity.move_toward(input * max_speed, reverse_decel * control * delta)
	else:
		var angle := velocity.angle_to(input)
		var max_turn := turn_rate * control * delta
		var direction := velocity.normalized().rotated(clampf(angle, -max_turn, max_turn))
		var target := max_speed * minf(input.length(), 1.0)
		velocity = direction * move_toward(speed, target, momentum_decay * drag * delta)

	var limit := max_momentum
	if state == State.GROUND and _ground_speed_factor < 1.0:
		limit = max_speed * _ground_speed_factor
	velocity = velocity.limit_length(limit)
	var incoming := velocity
	move_and_slide()
	return incoming


func _wants_dash() -> bool:
	return _dash_cooldown_left <= 0.0 and Input.is_action_just_pressed("dash")


func _start_jump() -> void:
	state = State.AIR
	_jumping = true
	_drop_height = -1.0
	_jump_walls = _touching_walls()
	_air_left = jump_duration
	_buffer_left = 0.0
	_coyote_left = 0.0
	jumped.emit()


## Pulo extra: pode mudar a direção do embalo sem perder velocidade.
func _air_jump(input: Vector2) -> void:
	air_jumps_left -= 1
	if input != Vector2.ZERO:
		velocity = input.normalized() * velocity.length()
	_apply_dash_boost()
	_start_jump()


func _apply_dash_boost() -> void:
	if _boost_left <= 0.0:
		return
	var direction := velocity.normalized() if velocity != Vector2.ZERO else facing
	velocity = direction * clampf(velocity.length(), dash_jump_speed, max_momentum)
	_boost_left = 0.0


func _land() -> void:
	var was_jumping := _jumping
	_jumping = false
	_refill_normal = Vector2.ZERO
	if is_over_hole(global_position):
		_start_fall()
		return
	state = State.GROUND
	if was_jumping:
		landed.emit()
	_released_normal = Vector2.ZERO
	can_air_dash = true
	air_jumps_left = max_air_jumps
	_coyote_left = coyote_time
	if _jump_requested():
		_apply_dash_boost()
		_start_jump()


func _start_dash(direction: Vector2, in_air: bool) -> void:
	state = State.DASH
	_released_normal = Vector2.ZERO
	_jump_walls.clear()
	_dash_direction = direction.normalized()
	_dash_in_air = in_air
	_dash_entry_speed = _wall_speed if _wall_speed > 0.0 else velocity.length()
	_wall_speed = 0.0
	_dash_left = dash_duration
	_dash_cooldown_left = dash_duration + dash_cooldown
	dash_started.emit()
	if in_air:
		can_air_dash = false
		if _height > 1.0:
			_jumping = true


func _dash_exit_velocity() -> float:
	return clampf(_dash_entry_speed, dash_exit_speed, max_momentum)


func _end_dash() -> void:
	velocity = _dash_direction * _dash_exit_velocity()
	_boost_left = dash_jump_window
	# Depois de um dash no ar, a queda recomeça devagar a partir da altura atual.
	if _dash_in_air and _jumping:
		_drop_height = _height
		_air_left = jump_duration * 0.5
	if is_over_hole(global_position):
		# Sem chão: um instante no ar para pular ou dar o dash aéreo antes de cair.
		var remaining := _air_left if _dash_in_air else 0.0
		if remaining < dash_end_grace:
			_jumping = false
		_air_left = maxf(remaining, dash_end_grace)
		state = State.AIR
	elif not _dash_in_air:
		_jumping = false
		state = State.GROUND
		_coyote_left = coyote_time
	elif _air_left > 0.0:
		state = State.AIR
	else:
		_land()


func _try_wall_grab(incoming: Vector2) -> bool:
	if incoming.length() < wall_grab_min_speed:
		return false
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		# Barreiras de fogo empurram, mas não dá para se agarrar nelas.
		var collider := collision.get_collider() as Node
		if collider and collider.is_in_group("no_wall_grab"):
			continue
		var normal := collision.get_normal()
		if state == State.AIR and (normal.dot(_released_normal) > 0.9 or _jump_walls.has(normal.round())):
			continue
		if incoming.normalized().dot(-normal) >= wall_grab_alignment:
			_grab_wall(normal, incoming.length())
			return true
	return false


func _grab_wall(normal: Vector2, speed: float) -> void:
	state = State.WALL
	_wall_normal = normal
	_wall_left = wall_grab_time
	_wall_speed = clampf(speed, dash_exit_speed, max_momentum)
	_refill_normal = normal.round()
	velocity = Vector2.ZERO
	can_air_dash = true
	air_jumps_left = max_air_jumps
	_boost_left = 0.0
	_dash_cooldown_left = 0.0


## Direções das paredes encostadas no personagem.
func _touching_walls() -> Array[Vector2]:
	var walls: Array[Vector2] = []
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if test_move(global_transform, side * 1.5):
			walls.append(-side)
	return walls


## Espelha a direção se ela apontar para dentro da parede; paralela é permitida.
func _away_from_wall(direction: Vector2) -> Vector2:
	if direction.dot(_wall_normal) < -0.1:
		return direction.bounce(_wall_normal).normalized()
	return direction


func _wall_jump(input: Vector2) -> void:
	var tangent := input - _wall_normal * input.dot(_wall_normal)
	var direction := (_wall_normal + tangent * 0.8).normalized()
	velocity = direction * maxf(wall_jump_speed, _wall_speed)
	facing = direction
	_wall_speed = 0.0
	_start_jump()
	# Saindo num wall jump, dá para voltar e grudar na mesma parede.
	_jump_walls.clear()


func _start_fall() -> void:
	state = State.FALL
	_jumping = false
	_fall_left = fall_time
	_buffer_left = 0.0
	_wall_speed = 0.0
	_boost_left = 0.0
	fell.emit()


func _respawn() -> void:
	global_position = safe_position
	_released_normal = Vector2.ZERO
	_refill_normal = Vector2.ZERO
	_jump_walls.clear()
	velocity = Vector2.ZERO
	state = State.GROUND
	can_air_dash = true
	air_jumps_left = max_air_jumps
	_trail_anchor = global_position
	_dash_cooldown_left = 0.0
	_coyote_left = coyote_time
	_height = 0.0
	# Teleporte: sem interpolar o trajeto desde o buraco.
	reset_physics_interpolation()
	respawned.emit()


func _jump_blocked() -> bool:
	return _combat != null and _combat.blocks_jump()


func _jump_requested() -> bool:
	return _buffer_left > 0.0 and not _jump_blocked()


## Usado pelo golpe para cima: pula agora se ainda houver como.
## Começa o Hyper Jump. O Combat decide quando (barra cheia) e move `super_target`.
func start_super() -> bool:
	if state == State.FALL or state == State.SUPER:
		return false
	_super_momentum = velocity
	super_target = global_position
	state = State.SUPER
	_super_time = 0.0
	_super_dropping = false
	_jumping = false
	_drop_height = -1.0
	_buffer_left = 0.0
	jumped.emit()
	return true


## Cai já no ponto mirado (ou quando o tempo no alto acaba).
func drop_super() -> void:
	if state != State.SUPER or _super_dropping:
		return
	_super_dropping = true
	_super_drop_left = super_fall_time
	_super_drop_height = _height


func is_super_dropping() -> bool:
	return state == State.SUPER and _super_dropping


func _process_super(delta: float) -> void:
	_super_time += delta
	var next: Vector2
	if not _super_dropping:
		var rise := clampf(_super_time / maxf(super_rise_time, 0.01), 0.0, 1.0)
		_height = sin(rise * PI * 0.5) * super_height
		next = global_position.lerp(super_target, 1.0 - exp(-super_steer * delta))
		if _super_time >= super_hang_time:
			drop_super()
	else:
		_super_drop_left -= delta
		var progress := clampf(1.0 - _super_drop_left / maxf(super_fall_time, 0.01), 0.0, 1.0)
		_height = _super_drop_height * (1.0 - progress * progress)
		# Chega exatamente ao alvo no fim da queda.
		var steps := maxf(_super_drop_left / delta, 1.0)
		next = global_position + (super_target - global_position) / steps
	velocity = (next - global_position) / delta
	move_and_slide()
	if _super_dropping and _super_drop_left <= 0.0:
		_height = 0.0
		velocity = _super_momentum
		_jumping = true
		super_landed.emit(global_position)
		_land()


## Direção do dash atual (ou do último).
func get_dash_direction() -> Vector2:
	return _dash_direction


func is_airborne() -> bool:
	return state == State.AIR or (state == State.DASH and _dash_in_air)


func can_be_hit() -> bool:
	# Dash é defesa; o pulo alto passa por cima.
	if state == State.FALL or state == State.DASH or state == State.SUPER or _invincible_left > 0.0:
		return false
	return not (state == State.AIR and _height > jump_dodge_height)


func take_hit(from: Vector2, damage: int = 1, knockback: bool = true) -> bool:
	if not can_be_hit():
		return false
	health -= damage
	_invincible_left = hurt_invincibility
	if health <= 0:
		_die()
	elif knockback:
		var away := (global_position - from).normalized()
		velocity = away * hurt_knockback
	damaged.emit(health)
	return true


func _die() -> void:
	died.emit()
	health = max_health
	safe_position = _spawn_position
	_respawn()


## O dash só tem animação própria quando é feito no ar.
func is_air_dashing() -> bool:
	return state == State.DASH and _dash_in_air


## Altura do pulo (o desenho sobe por ela); usada pelo sprite para saber se sobe ou desce.
func visual_height() -> float:
	return _height


## Morte na hora, sem invencibilidade que salve (lava subindo).
func kill() -> void:
	_die()


## Para o player e tudo que ele faz (cutscene, entrada e saída de fase).
func freeze() -> void:
	velocity = Vector2.ZERO
	process_mode = Node.PROCESS_MODE_DISABLED


func unfreeze() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT


## Novo ponto de retorno quando a vida zera.
func set_checkpoint(point: Vector2) -> void:
	_spawn_position = point


func get_spikes_at(point: Vector2) -> Spikes:
	for node in get_tree().get_nodes_in_group("spikes"):
		var spikes := node as Spikes
		if spikes.contains(point):
			return spikes
	return null


func is_over_hole(point: Vector2) -> bool:
	if BridgeFloor.is_void(point):
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = HOLE_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _save_safe_position() -> void:
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var point := global_position + offset * safe_ground_margin
		if is_over_hole(point) or get_spikes_at(point):
			return
	safe_position = global_position


func _update_visual(delta: float) -> void:
	var target_height := 0.0
	if state == State.SUPER:
		# A altura do Hyper Jump é controlada em `_process_super`.
		target_height = _height
	elif state == State.WALL and not _jumping:
		# Escorrega: a altura desce aos poucos até o fim do agarre.
		target_height = _height * maxf(1.0 - delta / maxf(_wall_left, delta), 0.0)
	elif _jumping and state == State.DASH and _dash_in_air:
		target_height = _height
	elif _jumping and state == State.AIR and _drop_height >= 0.0:
		var fallen := clampf(1.0 - _air_left / (jump_duration * 0.5), 0.0, 1.0)
		target_height = _drop_height * cos(fallen * PI * 0.5)
	elif _jumping and (state == State.AIR or state == State.WALL):
		var progress := clampf(1.0 - _air_left / jump_duration, 0.0, 1.0)
		target_height = sin(progress * PI) * jump_height
	_height = move_toward(_height, target_height, 150.0 * delta)
	_visual.position.y = -_height

	var fall_scale := clampf(_fall_left / fall_time, 0.0, 1.0) if state == State.FALL else 1.0
	_visual.scale = Vector2.ONE * fall_scale
	if state == State.SUPER:
		_visual.scale = Vector2.ONE * (1.0 + super_grow * _height / maxf(super_height, 1.0))
	_shadow.visible = state != State.FALL

	# Cor indica o estado: grudado, em dash ou sem dash aéreo.
	if state == State.WALL:
		_body.color = wall_color
	elif state == State.DASH:
		_body.color = dash_color
	elif not can_air_dash:
		_body.color = spent_color
	else:
		_body.color = _body_color


## Deixa cópias do corpo a intervalos fixos de distância.
func _update_trail() -> void:
	if state == State.FALL or velocity.length() < trail_min_speed:
		_trail_anchor = global_position
		return
	var spacing := maxf(trail_spacing, 1.0)
	while global_position.distance_to(_trail_anchor) >= spacing:
		_trail_anchor = _trail_anchor.move_toward(global_position, spacing)
		_spawn_ghost(_trail_anchor)


func _spawn_ghost(point: Vector2) -> void:
	var ghost := Sprite2D.new()
	var art := _sprite
	ghost.texture = art.texture
	ghost.region_enabled = true
	ghost.region_rect = art.region_rect
	ghost.flip_h = art.flip_h
	ghost.offset = art.offset
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_scale = art.global_scale
	ghost.global_rotation = art.global_rotation
	# Silhueta chapada na cor do rastro (a do corpo, se não houver cor).
	var shader := ShaderMaterial.new()
	shader.shader = TRAIL_SHADER
	shader.set_shader_parameter("flash_color", trail_color if trail_color.a > 0.0 else _body.color)
	shader.set_shader_parameter("amount", trail_tint)
	ghost.material = shader
	ghost.modulate.a = trail_alpha
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ghost.add_to_group("trail")
	get_parent().add_child(ghost)
	# Antes do player na árvore, para ser desenhado atrás dele.
	get_parent().move_child(ghost, get_index())
	ghost.global_position = art.global_position - global_position + point
	var tween := ghost.create_tween()
	tween.set_parallel()
	tween.tween_property(ghost, "modulate:a", 0.0, trail_lifetime)
	tween.tween_property(ghost, "scale", ghost.scale * trail_shrink, trail_lifetime)
	tween.chain().tween_callback(ghost.queue_free)