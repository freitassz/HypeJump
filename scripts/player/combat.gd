class_name Combat
extends Node
## Armas do player: katana (combo de 3 e golpe para cima), kunai e dash-attack.
## Nunca altera o movimento: atacar acontece em movimento.

## Qual arma ou golpe acertou; usado pelo game feel (câmera, partículas, pausa).
enum HitKind { COMBO, FINISHER, LAUNCH, DASH, KUNAI, WAVE, SUPER }

signal hit_landed(enemy: Enemy, kind: HitKind)
## A katana destruiu um projétil inimigo.
signal projectile_destroyed(at: Vector2)
## A katana devolveu um projétil (pedra do boss).
signal projectile_deflected(at: Vector2)

@export_group("Katana")
@export var swing_duration: float = 0.12
## Atraso até o corte acertar; dá tempo de apertar o pulo junto.
@export var swing_startup: float = 0.04
## Intervalo entre os golpes 1 e 2 do combo.
@export var swing_interval: float = 0.14
## Descanso depois do terceiro golpe.
@export var finisher_recovery: float = 0.3
## Tempo para continuar o combo depois que o golpe libera.
@export var combo_window: float = 0.35
@export var attack_buffer: float = 0.2
@export var reach: float = 24.0
@export var finisher_reach: float = 32.0
## Abertura do arco em graus.
@export var arc_degrees: float = 120.0
@export var damage: int = 1
@export var finisher_damage: int = 2
@export var knockback: float = 90.0
@export var finisher_knockback: float = 200.0

@export_group("Cores")
@export var slash_color: Color = Color(1.0, 1.0, 1.0, 0.75)
@export var finisher_color: Color = Color(1.0, 0.85, 0.35, 0.85)
@export var launch_color: Color = Color(0.5, 1.0, 0.9, 0.85)
@export var kunai_color: Color = Color(0.85, 0.95, 1.0)
@export var wave_color: Color = Color(0.6, 1.0, 1.0, 0.9)

@export_group("Golpe para cima")
## Diferença máxima entre apertar pulo e ataque.
@export var launch_window: float = 0.07
@export var launch_duration: float = 0.16
@export var launch_recovery: float = 0.3
@export var launch_reach: float = 30.0
@export var launch_damage: int = 1
## Velocidade para a frente dada ao inimigo.
@export var launch_push: float = 130.0

@export_group("Kunai")
@export var kunai_cooldown: float = 0.25
@export var kunai_speed: float = 360.0
@export var kunai_damage: int = 1
@export var kunai_knockback: float = 80.0

@export_group("Mira")
## Correção máxima em direção ao inimigo mais próximo (graus).
@export var assist_degrees: float = 15.0
@export var assist_range: float = 170.0

@export_group("Dash-attack")
@export var dash_damage: int = 1
@export var dash_hit_radius: float = 7.0
## Empurrão na direção do dash.
@export var dash_knockback: float = 140.0

@export_group("Onda de corte")
## Custo em níveis de Hype.
@export var wave_cost_levels: int = 1
@export var wave_speed: float = 260.0
@export var wave_range: float = 160.0
@export var wave_damage: int = 2
@export var wave_knockback: float = 120.0
@export var wave_cooldown: float = 0.25
## Com a barra cheia, segurar o Especial por este tempo solta o Hyper Jump;
## soltar antes dispara a onda.
@export var special_hold_time: float = 0.35

@export_group("Hyper Jump")
## Distância máxima da mira a partir do ponto do salto.
@export var super_aim_radius: float = 100.0
## 2 deixa o inimigo comum (3 de vida) vivo no ar para continuar o combo.
@export var super_damage: int = 2
@export var super_radius: float = 48.0
## Empurrão para fora do centro, junto com o lançamento para o alto.
@export var super_push: float = 70.0
@export var super_reticle_color: Color = Color(1.0, 0.9, 0.35, 0.8)

@export_group("Pausa no acerto")
## Congela o jogo por um instante (segundos; 0 desliga). Pausas juntas não somam: vale a maior.
@export var pause_combo: float = 0.03
@export var pause_finisher: float = 0.07
@export var pause_launch: float = 0.06
@export var pause_dash: float = 0.04
@export var pause_kunai: float = 0.0
@export var pause_deflect: float = 0.05
@export var pause_wave: float = 0.03
## Pausa do impacto do Hyper Jump (mesmo sem acertar ninguém).
@export var pause_super: float = 0.1
## Somado à pausa do golpe que mata.
@export var pause_kill_bonus: float = 0.03
@export var pause_player_hurt: float = 0.08
## Velocidade do jogo durante a pausa.
@export_range(0.0, 1.0) var pause_time_scale: float = 0.05

## 0, 1 ou 2: qual golpe do combo é o atual.
var combo_step: int = 0
var swinging: bool = false
var launching: bool = false
var aim: Vector2 = Vector2.RIGHT
var using_pad: bool = false

var _swing_time: float = 0.0
var _ready_in: float = 0.0
var _combo_left: float = 0.0
var _attack_buffered: float = 0.0
var _attack_age: float = 99.0
var _jump_age: float = 99.0
var _kunai_left: float = 0.0
var _swing_hits: Array[Node] = []
var _dash_hits: Array[Node] = []
var _slash_drawn: bool = false
## Momento (tempo real, ms) em que a pausa atual acaba; 0 = sem pausa.
var _pause_until_ms: int = 0
## Há quanto tempo o Especial está segurado, enquanto ainda não decidiu o poder.
var _special_held: float = 0.0
var _special_pending: bool = false
var _wave_left: float = 0.0
var _super_origin: Vector2
var _reticle: Node2D

@onready var _player: Player = get_parent()
@onready var _hype: Hype = _player.get_node_or_null("Hype") as Hype


func _ready() -> void:
	_player.dash_started.connect(_on_dash_started)
	_player.respawned.connect(_cancel_swing)
	_player.damaged.connect(func(_health: int) -> void: hit_pause(pause_player_hurt))
	_player.super_landed.connect(_on_super_landed)
	hit_landed.connect(_on_hit_landed)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouse:
		using_pad = false


## O pulo não começa no meio de um golpe, fora da janela do golpe para cima.
func blocks_jump() -> bool:
	return swinging and not launching and _swing_time > launch_window


func _physics_process(delta: float) -> void:
	_ready_in = maxf(_ready_in - delta, 0.0)
	_kunai_left = maxf(_kunai_left - delta, 0.0)
	_attack_buffered = maxf(_attack_buffered - delta, 0.0)
	if _ready_in <= 0.0:
		_combo_left = maxf(_combo_left - delta, 0.0)
	_wave_left = maxf(_wave_left - delta, 0.0)
	_attack_age += delta
	_jump_age += delta
	if Input.is_action_just_pressed("jump"):
		_jump_age = 0.0
	if Input.is_action_just_pressed("attack"):
		_attack_age = 0.0
		_attack_buffered = attack_buffer
	if Input.is_action_just_pressed("special"):
		_special_held = 0.0
		_special_pending = true

	if _player.state == Player.State.SUPER:
		_process_super()
		return
	if _player.state == Player.State.FALL:
		_cancel_swing()
		_special_pending = false
		return

	if _process_special(delta):
		return

	# Pulo e ataque quase juntos, em qualquer ordem: golpe para cima.
	var together := _attack_age <= launch_window and _jump_age <= launch_window
	# Vale com a espada livre ou convertendo um golpe recém-começado.
	var can_launch := _ready_in <= 0.0 or (swinging and _swing_time <= launch_window)
	if together and not launching and can_launch:
		_start_launch()
	elif _attack_buffered > 0.0 and _ready_in <= 0.0:
		_start_swing()

	if Input.is_action_just_pressed("throw") and _kunai_left <= 0.0:
		_throw_kunai()

	if swinging:
		_process_swing(delta)
	if _player.state == Player.State.DASH:
		_process_dash_attack()


## Direção da mira: analógico direito, direção do movimento no controle ou mouse.
func get_aim_direction(target_range: float) -> Vector2:
	var direction := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if direction.length() < 0.3:
		if using_pad:
			direction = _player.facing
		else:
			direction = _player.get_global_mouse_position() - _player.global_position
	if direction == Vector2.ZERO:
		direction = _player.facing
	return _assisted(direction.normalized(), target_range)


func _assisted(direction: Vector2, target_range: float) -> Vector2:
	var best := direction
	var best_distance := target_range
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.is_alive():
			continue
		var offset := enemy.global_position - _player.global_position
		if offset.length() < best_distance and absf(direction.angle_to(offset)) <= deg_to_rad(assist_degrees):
			best = offset.normalized()
			best_distance = offset.length()
	return best


func _start_swing() -> void:
	_attack_buffered = 0.0
	combo_step = (combo_step + 1) % 3 if _combo_left > 0.0 else 0
	var finisher := combo_step == 2
	swinging = true
	launching = false
	_swing_time = 0.0
	_slash_drawn = false
	_swing_hits.clear()
	aim = get_aim_direction(finisher_reach * 2.0)
	_ready_in = finisher_recovery if finisher else swing_interval
	# Depois do terceiro golpe o combo recomeça.
	_combo_left = 0.0 if finisher else combo_window


func _start_launch() -> void:
	_attack_buffered = 0.0
	_attack_age = 99.0
	swinging = true
	launching = true
	_swing_time = 0.0
	_slash_drawn = false
	_swing_hits.clear()
	aim = get_aim_direction(launch_reach * 2.0)
	combo_step = 0
	_combo_left = 0.0
	_ready_in = launch_recovery


func _process_swing(delta: float) -> void:
	_swing_time += delta
	var duration := launch_duration if launching else swing_duration
	var startup := 0.0 if launching else swing_startup
	if _swing_time >= startup:
		if not _slash_drawn:
			_draw_slash()
		_apply_swing()
	if _swing_time >= duration:
		swinging = false
		launching = false


## Toque no Especial = Onda de corte; segurar com a barra cheia = Hyper Jump.
## Sem a barra cheia não há o que esperar: a onda sai na hora do aperto.
## Devolve true se o Hyper Jump começou (o resto do quadro é ignorado).
func _process_special(delta: float) -> bool:
	if not _special_pending or _hype == null:
		_special_pending = false
		return false
	if _hype.is_full() and Input.is_action_pressed("special"):
		_special_held += delta
		if _special_held < special_hold_time:
			return false
		_special_pending = false
		_start_super()
		return true
	_special_pending = false
	if _wave_left <= 0.0 and _hype.spend(_hype.level_size() * wave_cost_levels):
		_fire_wave()
	return false


func _fire_wave() -> void:
	_wave_left = wave_cooldown
	var wave := SlashWave.new()
	wave.color = wave_color
	wave.direction = get_aim_direction(assist_range)
	wave.speed = wave_speed
	wave.max_distance = wave_range
	wave.damage = wave_damage
	wave.knockback = wave_knockback
	wave.hit_enemy.connect(func(enemy: Enemy) -> void: hit_landed.emit(enemy, HitKind.WAVE))
	wave.projectile_destroyed.connect(func(at: Vector2) -> void: projectile_destroyed.emit(at))
	wave.projectile_deflected.connect(func(at: Vector2) -> void: projectile_deflected.emit(at))
	_player.get_parent().add_child(wave)
	wave.global_position = _player.global_position + wave.direction * 6.0
	wave.reset_physics_interpolation()


func _start_super() -> void:
	if not _player.start_super():
		return
	_hype.spend(_hype.max_value)
	_cancel_swing()
	_attack_buffered = 0.0
	_super_origin = _player.global_position
	_reticle = _make_reticle()
	_player.get_parent().add_child(_reticle)
	_update_super_target()


## Lá no alto: a mira escolhe onde cair; Katana cai na hora.
func _process_super() -> void:
	_update_super_target()
	if _attack_age <= 0.0 and not _player.is_super_dropping():
		_attack_buffered = 0.0
		_player.drop_super()


func _update_super_target() -> void:
	var offset: Vector2
	if using_pad:
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if stick.length() < 0.3:
			stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		offset = stick * super_aim_radius
	else:
		offset = _player.get_global_mouse_position() - _super_origin
	var target := _super_origin + offset.limit_length(super_aim_radius)
	# Depois de começar a cair, o alvo não muda mais.
	if not _player.is_super_dropping():
		_player.super_target = target
	if _reticle:
		_reticle.global_position = _player.super_target


func _on_super_landed(at: Vector2) -> void:
	if _reticle:
		_reticle.queue_free()
		_reticle = null
	hit_pause(pause_super)
	for node in get_tree().get_nodes_in_group("breakables"):
		var plant := node as Plant
		if plant and plant.global_position.distance_to(at) <= super_radius + plant.radius:
			plant.smash(plant.global_position - at)
	for shot in get_tree().get_nodes_in_group("enemy_projectiles"):
		if shot.global_position.distance_to(at) <= super_radius:
			_break_shot(shot)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if not enemy.is_alive():
			continue
		var offset := enemy.global_position - at
		if offset.length() > super_radius + enemy.radius:
			continue
		var away := offset.normalized() if offset.length() > 0.5 else Vector2.RIGHT
		if enemy.launch(super_damage, away * super_push):
			hit_landed.emit(enemy, HitKind.SUPER)


## Círculo no chão mostrando onde o Hyper Jump vai cair (do tamanho do impacto).
func _make_reticle() -> Node2D:
	var ring := Line2D.new()
	ring.width = 1.0
	ring.default_color = super_reticle_color
	ring.closed = true
	for i in 24:
		var point := Vector2.from_angle(TAU * i / 24.0) * super_radius
		# Achatado como a sombra (vista de cima, um pouco inclinada).
		ring.add_point(Vector2(point.x, point.y * 0.6))
	var cross := Polygon2D.new()
	cross.polygon = PackedVector2Array([Vector2(0, -3), Vector2(3, 0), Vector2(0, 3), Vector2(-3, 0)])
	cross.color = super_reticle_color
	ring.add_child(cross)
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return ring


## Destrói um projétil inimigo, ou o devolve se ele souber voltar.
func _break_shot(shot: Node2D) -> void:
	if shot.has_method("deflect"):
		shot.deflect()
		projectile_deflected.emit(shot.global_position)
		hit_pause(pause_deflect)
	else:
		projectile_destroyed.emit(shot.global_position)
		shot.queue_free()


func _current_hit_kind() -> HitKind:
	if launching:
		return HitKind.LAUNCH
	return HitKind.FINISHER if combo_step == 2 else HitKind.COMBO


func _current_reach() -> float:
	if launching:
		return launch_reach
	return finisher_reach if combo_step == 2 else reach


func _in_arc(point: Vector2, extra: float) -> bool:
	var offset := point - _player.global_position
	if offset.length() > _current_reach() + extra:
		return false
	# Encostado no personagem conta, mesmo fora do ângulo.
	return offset.length() <= extra + 6.0 or absf(aim.angle_to(offset)) <= deg_to_rad(arc_degrees * 0.5)


func _apply_swing() -> void:
	# O corte também quebra o mato.
	for node in get_tree().get_nodes_in_group("breakables"):
		var plant := node as Plant
		if plant and _in_arc(plant.global_position, plant.radius):
			plant.smash(aim)
	# A katana destrói projéteis inimigos.
	for shot in get_tree().get_nodes_in_group("enemy_projectiles"):
		if _in_arc(shot.global_position, 6.0):
			_break_shot(shot)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if _swing_hits.has(enemy) or not enemy.is_alive() or not _in_arc(enemy.global_position, enemy.radius):
			continue
		_swing_hits.append(enemy)
		var landed := false
		if launching:
			landed = enemy.launch(launch_damage, aim * launch_push)
		else:
			var finisher := combo_step == 2
			var force := finisher_knockback if finisher else knockback
			landed = enemy.take_hit(finisher_damage if finisher else damage, aim * force)
		if not landed:
			continue
		# Acertar com a katana devolve o dash aéreo.
		_player.can_air_dash = true
		hit_landed.emit(enemy, _current_hit_kind())


func _on_hit_landed(enemy: Enemy, kind: HitKind) -> void:
	# O impacto do Hyper Jump já pausa uma vez em `_on_super_landed`.
	var duration: float = [pause_combo, pause_finisher, pause_launch, pause_dash, pause_kunai,
			pause_wave, 0.0][kind]
	if not enemy.is_alive():
		duration += pause_kill_bonus
	hit_pause(duration)


## Congela o jogo por `duration` segundos de tempo real. Se já houver pausa,
## só estende até o fim mais tardio: pausas não somam.
func hit_pause(duration: float) -> void:
	if duration <= 0.0:
		return
	var end_ms := Time.get_ticks_msec() + roundi(duration * 1000.0)
	_pause_until_ms = maxi(_pause_until_ms, end_ms)
	Engine.time_scale = pause_time_scale


## Em `_process`, que continua rodando a cada quadro mesmo com o jogo quase parado.
func _process(_delta: float) -> void:
	if _pause_until_ms > 0 and Time.get_ticks_msec() >= _pause_until_ms:
		_pause_until_ms = 0
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _throw_kunai() -> void:
	_kunai_left = kunai_cooldown
	var kunai := Kunai.new()
	kunai.direction = get_aim_direction(assist_range)
	kunai.speed = kunai_speed
	kunai.damage = kunai_damage
	kunai.color = kunai_color
	kunai.knockback = kunai_knockback
	kunai.hit_enemy.connect(func(enemy: Enemy) -> void: hit_landed.emit(enemy, HitKind.KUNAI))
	var world := _player.get_parent()
	world.add_child(kunai)
	kunai.global_position = _player.global_position + kunai.direction * 8.0
	kunai.reset_physics_interpolation()


func _process_dash_attack() -> void:
	for node in get_tree().get_nodes_in_group("breakables"):
		var plant := node as Plant
		if plant and plant.global_position.distance_to(_player.global_position) <= plant.radius + dash_hit_radius:
			plant.smash(_player.velocity)
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if _dash_hits.has(enemy) or not enemy.is_alive():
			continue
		if enemy.global_position.distance_to(_player.global_position) <= enemy.radius + dash_hit_radius:
			_dash_hits.append(enemy)
			if enemy.take_hit(dash_damage, _player.velocity.normalized() * dash_knockback):
				hit_landed.emit(enemy, HitKind.DASH)


func _on_dash_started() -> void:
	_dash_hits.clear()
	# O dash cancela o golpe.
	_cancel_swing()


func _cancel_swing() -> void:
	swinging = false
	launching = false


## Rastro do corte, desenhado junto do corpo.
func _draw_slash() -> void:
	_slash_drawn = true
	var length := _current_reach()
	var half := deg_to_rad(arc_degrees * 0.5)
	var points := PackedVector2Array()
	for i in 9:
		points.append(Vector2.from_angle(lerpf(-half, half, i / 8.0)) * length)
	for i in 9:
		var t := i / 8.0
		# Borda interna em forma de lua; o lado alterna a cada golpe.
		var angle := lerpf(half, -half, t)
		var side := 1.0 - t if combo_step == 1 else t
		points.append(Vector2.from_angle(angle) * length * lerpf(0.9, 0.5, side))
	var slash := Polygon2D.new()
	slash.polygon = points
	slash.rotation = aim.angle()
	if launching:
		slash.color = launch_color
	elif combo_step == 2:
		slash.color = finisher_color
	else:
		slash.color = slash_color
	_player.get_node("Visual").add_child(slash)
	var tween := slash.create_tween()
	if launching:
		tween.parallel().tween_property(slash, "position:y", -14.0, launch_duration)
	tween.parallel().tween_property(slash, "modulate:a", 0.0, 0.14)
	tween.tween_callback(slash.queue_free)
