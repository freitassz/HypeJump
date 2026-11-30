extends Boss
## Carneiro (boss da Planície), em três fases (a cada terço da vida).
## Leva dano atordoado (bater na parede ou num pilar) ou por pedras devolvidas com a katana.
## Fase 1: investida, pisão e salto esmagador.
## Fase 2: investida em curva e debandada; espinhos em dois cantos.
## Fase 3: investidas duplas, mais rápido; mais espinhos e os pilares voltam.

enum Mode { STALK, WINDUP, CHARGE, STUNNED, REST, STOMP, LEAP, CURVE, STAMPEDE, ROAR }
enum Attack { CHARGE, STOMP, LEAP, CURVE, STAMPEDE }

const SPIKES := preload("res://scenes/objects/spikes.tscn")

## Área da arena em coordenadas globais, usada pela debandada e pelos espinhos.
@export var arena_rect: Rect2 = Rect2(160, 20, 360, 220)
@export var stalk_speed: float = 42.0
## Tempo andando antes do próximo ataque.
@export var stalk_time: float = 0.7
@export var rest_time: float = 0.45
## Rapidez de cada fase (1, 2, 3).
@export var phase_speed: Array[float] = [1.0, 1.1, 1.25]
## Duração do atordoamento em cada fase.
@export var phase_stun: Array[float] = [2.4, 2.1, 1.9]
## Rugido na troca de fase (sem levar dano).
@export var roar_time: float = 1.4

@export_group("Investida")
@export var windup_time: float = 0.7
## Aviso antes da segunda investida seguida.
@export var chain_windup_time: float = 0.45
## No fim do aviso a mira trava, para dar tempo de desviar.
@export var aim_lock_time: float = 0.26
@export var aim_lead: float = 0.2
@export var charge_speed: float = 245.0
## Sem bater em nada neste tempo, ele para sozinho (sem atordoar).
@export var max_charge_time: float = 2.0

@export_group("Curva")
@export var curve_speed: float = 180.0
## Quanto consegue virar atrás do player (radianos por segundo).
@export var curve_turn: float = 1.7
@export var curve_time: float = 3.0

@export_group("Pilar e pedras")
## Atordoamento extra ao derrubar um pilar.
@export var pillar_stun_bonus: float = 1.1
## Vida perdida com o pilar caindo em cima.
@export var pillar_damage: int = 3
@export var crash_rocks: int = 3
@export var rock_speed: float = 65.0
@export var rock_damage: int = 2

@export_group("Pisão")
@export var stomp_windup: float = 0.6
@export var stomp_height: float = 16.0
@export var stomp_shots: int = 12
@export var shot_speed: float = 80.0

@export_group("Salto")
@export var leap_time: float = 1.05
## Fração do salto em que ainda persegue o player; depois o alvo trava.
@export_range(0.0, 1.0) var leap_follow: float = 0.6
@export var leap_height: float = 48.0
## Quem estiver a esta distância na queda leva o golpe.
@export var leap_hit_radius: float = 24.0
@export var wave_radius: float = 100.0

@export_group("Debandada")
@export var stampede_waves: int = 3
@export var stampede_interval: float = 1.2
@export var stampede_speed: float = 120.0
@export var lamb_spacing: float = 20.0
## Quantas vagas seguidas ficam livres.
@export var stampede_gap: int = 3

@export_group("Cores")
@export var phase_colors: Array[Color] = [Color(0.78, 0.7, 0.62), Color(0.9, 0.6, 0.35), Color(0.95, 0.35, 0.25)]
@export var telegraph_color: Color = Color(1.0, 0.45, 0.3, 0.45)
@export var curve_color: Color = Color(0.75, 0.5, 1.0, 0.7)
@export var dust_color: Color = Color(0.85, 0.85, 0.95)

var mode: Mode = Mode.STALK
var phase: int = 1

var _mode_left: float = 1.0
var _charge_direction: Vector2 = Vector2.LEFT
var _charges_left: int = 0
var _last_attack: int = -1
## Ataques seguidos sem investida; evita ficar sem chance de atordoar.
var _since_charge: int = 0
var _waves_left: int = 0
var _wave_wait: float = 0.0
var _gap_slot: int = 0
## Lado de onde vem a debandada inteira; alternar faria brechas impossíveis de casar.
var _from_left: bool = true
var _leap_from: Vector2
var _leap_target: Vector2
var _telegraph: Line2D
var _mark: Line2D
var _stars: Node2D
var _warnings: Array[Node2D] = []

@onready var _horns: Node2D = $Visual/Horns


func _ready() -> void:
	super()
	_make_telegraph()
	_make_mark()
	_make_stars()


func is_vulnerable() -> bool:
	return mode == Mode.STUNNED


func is_enraged() -> bool:
	return phase >= 3


func is_dangerous() -> bool:
	return is_alive() and (mode == Mode.CHARGE or mode == Mode.CURVE)


func take_hit(damage: int, push: Vector2) -> bool:
	var hit := super(damage, push)
	if hit:
		_check_phase()
	return hit


## Dano que ignora a defesa (pedra devolvida, pilar caindo).
func damage_direct(amount: int, push: Vector2) -> void:
	if not is_alive() or mode == Mode.ROAR:
		return
	super(amount, push)
	_check_phase()


func _rest_height() -> float:
	if mode == Mode.STOMP:
		return sin(clampf(1.0 - _mode_left / stomp_windup, 0.0, 1.0) * PI) * stomp_height
	if mode == Mode.LEAP:
		return sin(clampf(1.0 - _mode_left / leap_time, 0.0, 1.0) * PI) * leap_height
	return 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_stars.visible = is_alive() and mode == Mode.STUNNED
	_stars.rotation += delta * 5.0
	if mode == Mode.CHARGE or mode == Mode.WINDUP or mode == Mode.CURVE:
		_horns.rotation = _charge_direction.angle()


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	var offset := player.global_position - global_position
	var haste: float = phase_speed[phase - 1]
	_mode_left -= delta
	match mode:
		Mode.STALK:
			_horns.rotation = offset.angle()
			var direction := steer(offset.normalized(), 22.0)
			walk(direction * stalk_speed * haste if offset.length() > radius + 14.0 else Vector2.ZERO)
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
				if _last_attack == Attack.CURVE:
					_set_mode(Mode.CURVE, curve_time)
				else:
					_set_mode(Mode.CHARGE, max_charge_time)
		Mode.CHARGE:
			_run(charge_speed * haste, player)
		Mode.CURVE:
			var turn := curve_turn * delta
			_charge_direction = _charge_direction.rotated(
					clampf(_charge_direction.angle_to(offset), -turn, turn))
			# Rastro de poeira mostrando a curva.
			if fmod(_mode_left, 0.12) < delta:
				Effects.burst(get_parent(), global_position - _charge_direction * radius, curve_color, 4, 30.0)
			_run(curve_speed * haste, player)
		Mode.STUNNED, Mode.REST:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_set_mode(Mode.REST, rest_time) if mode == Mode.STUNNED else _set_mode(Mode.STALK, stalk_time / haste)
		Mode.STOMP:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_ring(stomp_shots)
				_shake(0.7)
				_set_mode(Mode.REST, rest_time)
		Mode.LEAP:
			_process_leap(delta, player)
		Mode.STAMPEDE:
			_process_stampede(delta)
		Mode.ROAR:
			velocity = Vector2.ZERO
			if _mode_left <= 0.0:
				_finish_roar()
				_set_mode(Mode.STALK, stalk_time)


# --- Escolha de ataque ---

## Sorteia conforme a distância e a fase, sem repetir o anterior.
func _choose_attack(distance: float) -> void:
	var close := distance < 60.0
	var weights := {
		Attack.CHARGE: 1.0 if close else 3.0,
		Attack.STOMP: 3.0 if close else 0.3,
		Attack.LEAP: 2.0,
	}
	if phase >= 2:
		weights[Attack.CURVE] = 0.7 if close else 2.0
		weights[Attack.STAMPEDE] = 1.5
	if _since_charge >= 2:
		# Garante uma chance de fazê-lo bater.
		weights = {Attack.CHARGE: 1.0}
		if phase >= 2:
			weights[Attack.CURVE] = 1.0
	if weights.size() > 1:
		weights.erase(_last_attack)
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var pick := randf() * total
	for attack: int in weights:
		pick -= weights[attack]
		if pick <= 0.0:
			start_attack(attack)
			return
	start_attack(weights.keys().back())


func start_attack(attack: int) -> void:
	_last_attack = attack
	var charging := attack == Attack.CHARGE or attack == Attack.CURVE
	_since_charge = 0 if charging else _since_charge + 1
	var haste: float = phase_speed[phase - 1]
	match attack:
		Attack.CHARGE:
			_charges_left = 2 if phase >= 3 else 1
			_set_mode(Mode.WINDUP, windup_time / haste)
		Attack.CURVE:
			_charges_left = 1
			_set_mode(Mode.WINDUP, windup_time / haste)
		Attack.STOMP:
			_set_mode(Mode.STOMP, stomp_windup)
		Attack.LEAP:
			_leap_from = global_position
			_leap_target = global_position
			_set_mode(Mode.LEAP, leap_time)
		Attack.STAMPEDE:
			_waves_left = stampede_waves
			_wave_wait = 0.4
			_gap_slot = -1
			_from_left = randf() < 0.5
			_set_mode(Mode.STAMPEDE, 0.4 + stampede_interval * stampede_waves + 0.6)
			_shake(0.5)


# --- Investidas ---

func _run(speed: float, player: Player) -> void:
	velocity = _charge_direction * speed
	move_and_slide()
	if global_position.distance_to(player.global_position) <= radius + 6.0:
		player.take_hit(global_position)
	var wall := _head_on_collider()
	if wall:
		_crash(wall)
	elif _mode_left <= 0.0:
		_set_mode(Mode.REST, rest_time)


## O que foi batido de frente; raspar em ângulo raso só desliza.
func _head_on_collider() -> Object:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_normal().dot(_charge_direction) < -0.55:
			return collision.get_collider()
	return null


func _crash(wall: Object) -> void:
	_shake(0.9)
	Effects.burst(get_parent(), global_position + _charge_direction * radius,
			dust_color, 18, 110.0, -_charge_direction, 80.0, 0.35, 2.0)
	var pillar := wall as BreakPillar
	_charges_left -= 1
	if pillar:
		pillar.break_apart()
		_drop_rocks()
		velocity = Vector2.ZERO
		_set_mode(Mode.STUNNED, phase_stun[phase - 1] + pillar_stun_bonus)
		damage_direct(pillar_damage, _charge_direction)
		return
	_drop_rocks()
	if _charges_left > 0:
		# Investida encadeada: ricocheteia sem atordoar.
		_charge_direction = -_charge_direction
		_set_mode(Mode.WINDUP, chain_windup_time)
		return
	velocity = Vector2.ZERO
	_set_mode(Mode.STUNNED, phase_stun[phase - 1])


## Pedras saltam da batida na direção geral do player.
func _drop_rocks() -> void:
	var player := get_player()
	var back := -_charge_direction
	var aim := (player.global_position - global_position).normalized() if player else back
	if aim.dot(back) < 0.0:
		aim = back
	for i in crash_rocks:
		var rock := BossRock.new()
		rock.direction = aim.rotated((i - (crash_rocks - 1) * 0.5) * 0.55)
		rock.speed = rock_speed
		rock.damage = rock_damage
		rock.target = self
		get_parent().add_child(rock)
		rock.global_position = global_position + back * 4.0 + rock.direction * (radius + 4.0)
		rock.reset_physics_interpolation()


# --- Salto ---

func _process_leap(delta: float, player: Player) -> void:
	var progress := clampf(1.0 - _mode_left / leap_time, 0.0, 1.0)
	if progress <= leap_follow:
		_leap_target = player.global_position.clamp(
				arena_rect.position + Vector2.ONE * radius, arena_rect.end - Vector2.ONE * radius)
	_mark.global_position = _leap_target
	_mark.visible = true
	_mark.modulate.a = 1.0 if progress > leap_follow else 0.55
	var steps := maxf(_mode_left / delta, 1.0)
	velocity = (_leap_target - global_position) / steps / delta
	move_and_slide()
	if _mode_left <= 0.0:
		_mark.visible = false
		velocity = Vector2.ZERO
		if player.global_position.distance_to(global_position) <= leap_hit_radius:
			player.take_hit(global_position)
		var wave := Shockwave.new()
		wave.max_radius = wave_radius
		get_parent().add_child(wave)
		wave.global_position = global_position
		_shake(0.8)
		Effects.burst(get_parent(), global_position, dust_color, 24, 100.0)
		_set_mode(Mode.REST, rest_time + 0.2)


# --- Debandada ---

func _process_stampede(delta: float) -> void:
	velocity = Vector2.ZERO
	_wave_wait -= delta
	if _waves_left > 0 and _wave_wait <= 0.0:
		_spawn_lamb_wave()
		_waves_left -= 1
		_wave_wait = stampede_interval
	if _mode_left <= 0.0:
		_set_mode(Mode.REST, rest_time)


## Uma fileira atravessando a arena, com uma brecha perto da anterior.
func _spawn_lamb_wave() -> void:
	var slots := floori(arena_rect.size.y / lamb_spacing)
	var last := maxi(slots - stampede_gap, 0)
	if _gap_slot < 0:
		_gap_slot = randi_range(0, last)
	else:
		_gap_slot = clampi(_gap_slot + randi_range(-3, 3), 0, last)
	for slot in slots:
		if slot >= _gap_slot and slot < _gap_slot + stampede_gap:
			continue
		var lamb := StampedeLamb.new()
		lamb.velocity = Vector2(stampede_speed if _from_left else -stampede_speed, 0.0)
		lamb.distance = arena_rect.size.x - 12.0
		get_parent().add_child(lamb)
		lamb.global_position = Vector2(
				arena_rect.position.x + 6.0 if _from_left else arena_rect.end.x - 6.0,
				arena_rect.position.y + (slot + 0.5) * arena_rect.size.y / slots)
		lamb.reset_physics_interpolation()


# --- Fases ---

func _check_phase() -> void:
	if not is_alive():
		return
	var wanted := 1
	if health * 3 <= max_health:
		wanted = 3
	elif health * 3 <= max_health * 2:
		wanted = 2
	if wanted <= phase:
		return
	phase = wanted
	_telegraph.visible = false
	_mark.visible = false
	_since_charge = 0
	_set_mode(Mode.ROAR, roar_time)
	_shake(1.0)
	Effects.burst(get_parent(), global_position, phase_colors[phase - 1], 30, 140.0, Vector2.ZERO, 180.0, 0.5, 2.5)
	# Marca no chão onde os espinhos vão nascer.
	_clear_warnings()
	for area in _spike_areas(phase):
		var warning := Polygon2D.new()
		warning.polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
				area.end, Vector2(area.position.x, area.end.y)])
		warning.color = telegraph_color
		_add_to_floor(warning)
		_warnings.append(warning)


## Fim do rugido: a arena muda.
func _finish_roar() -> void:
	_clear_warnings()
	for area in _spike_areas(phase):
		var spikes := SPIKES.instantiate() as Spikes
		spikes.size = area.size
		spikes.add_to_group("boss_hazards")
		_add_to_floor(spikes)
		spikes.global_position = area.get_center()
	if phase >= 3:
		for node in get_tree().get_nodes_in_group("break_pillars"):
			(node as BreakPillar).restore()


## Cantos que ganham espinhos em cada fase.
func _spike_areas(which: int) -> Array[Rect2]:
	var size := Vector2(56, 40)
	var left := arena_rect.position.x
	var right := arena_rect.end.x - size.x
	var top := arena_rect.position.y
	var bottom := arena_rect.end.y - size.y
	if which == 2:
		return [Rect2(Vector2(right, top), size), Rect2(Vector2(left, bottom), size)]
	return [Rect2(Vector2(left, top), size), Rect2(Vector2(right, bottom), size)]


## Coisas do chão entram antes do player na árvore, para ficarem por baixo.
func _add_to_floor(node: Node2D) -> void:
	var player := get_player()
	var level := player.get_parent()
	level.add_child(node)
	level.move_child(node, player.get_index())


func _clear_warnings() -> void:
	for warning in _warnings:
		if is_instance_valid(warning):
			warning.queue_free()
	_warnings.clear()


func _clear_hazards() -> void:
	_clear_warnings()
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group("boss_hazards"):
		node.queue_free()


# --- Apoio ---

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


## Linha no chão mostrando para onde vai a investida; roxa quando vai fazer curva.
func _update_telegraph() -> void:
	var curving := _last_attack == Attack.CURVE
	var end := global_position + _charge_direction * (50.0 if curving else 600.0)
	var query := PhysicsRayQueryParameters2D.create(global_position, end, WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		end = wall.position
	_telegraph.points = PackedVector2Array([global_position, end])
	_telegraph.default_color = curve_color if curving else telegraph_color
	# Mira travada: a linha fica cheia.
	_telegraph.modulate.a = 1.0 if _mode_left <= aim_lock_time else 0.55
	_telegraph.visible = true


func _set_mode(next: Mode, time: float) -> void:
	mode = next
	_mode_left = time


## Chamado ao reiniciar a arena: volta tudo ao começo.
func _on_interrupted() -> void:
	phase = 1
	_last_attack = -1
	_since_charge = 0
	_charges_left = 0
	if _telegraph:
		_telegraph.visible = false
		_mark.visible = false
		_clear_hazards()
		for node in get_tree().get_nodes_in_group("break_pillars"):
			(node as BreakPillar).restore()
	_set_mode(Mode.STALK, stalk_time)


func _die(fell: bool = false) -> void:
	super(fell)
	_telegraph.visible = false
	_mark.visible = false
	_stars.visible = false
	_clear_hazards()


func _current_color() -> Color:
	var blinking := mode == Mode.WINDUP or mode == Mode.STOMP or mode == Mode.STAMPEDE or mode == Mode.ROAR
	if blinking and fmod(_mode_left, 0.14) > 0.07:
		return warn_color
	var color: Color = phase_colors[phase - 1]
	# Claro quando dá para bater.
	return color.lightened(0.35) if mode == Mode.STUNNED else color


func _make_telegraph() -> void:
	_telegraph = Line2D.new()
	_telegraph.width = 3.0
	_telegraph.top_level = true
	_telegraph.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_telegraph.visible = false
	add_child(_telegraph)
	# Desenhada antes do corpo, para ficar por baixo dele.
	move_child(_telegraph, 0)


## Sombra-alvo do salto.
func _make_mark() -> void:
	_mark = Line2D.new()
	_mark.width = 2.0
	_mark.default_color = Color(telegraph_color, 0.9)
	_mark.closed = true
	for i in 20:
		var point := Vector2.from_angle(TAU * i / 20.0) * leap_hit_radius
		_mark.add_point(Vector2(point.x, point.y * 0.7))
	_mark.top_level = true
	_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark.visible = false
	add_child(_mark)
	move_child(_mark, 0)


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
