class_name Enemy
extends CharacterBody2D
## Base dos inimigos: vida, empurrão, lançamento para o alto, buracos e retorno.

signal died

const HOLE_MASK: int = 1 << 5
const WALL_MASK: int = 1

@export var max_health: int = 3
## Cor do piscar ao apanhar e ao avisar um ataque.
@export var flash_color: Color = Color.WHITE
@export var warn_color: Color = Color(1.0, 0.95, 0.5)
## Pontos que vale ao ser abatido.
@export var score_value: int = 100
## Raio usado nos acertos.
@export var radius: float = 6.0
## Tamanho do desenho (mini bosses e chefes maiores). Não muda a colisão.
@export var visual_scale: float = 1.0
@export var detection_range: float = 170.0
## Atordoamento ao levar um golpe.
@export var stun_time: float = 0.2
@export var knockback_friction: float = 600.0
## Tempo no ar quando lançado.
@export var launch_time: float = 0.7
@export var launch_height: float = 24.0
## Tempo no ar ganho ao ser acertado lá em cima.
@export var juggle_time: float = 0.35
## Volta depois de morrer, para facilitar os testes (0 = não volta).
@export var revive_time: float = 3.0

@export_group("Deformação ao apanhar")
## Quanto estica na direção do empurrão (0 desliga).
@export var hit_stretch: float = 0.4
@export var hit_stretch_time: float = 0.18

@export_group("Partículas da morte")
@export var death_amount: int = 16
@export var death_speed: float = 90.0
@export var death_lifetime: float = 0.4
@export var death_size: float = 2.0

var health: int = 0
## Se estava no ar quando morreu (vale Hype extra).
var died_airborne: bool = false
## Cor de piscar/aviso neste instante (alpha 0 = nenhuma). O sprite usa para se pintar,
## já que o polígono `Body` fica invisível.
var feedback_color: Color = Color(0.0, 0.0, 0.0, 0.0)

var _stun_left: float = 0.0
var _air_left: float = 0.0
var _air_total: float = 0.0
var _air_peak: float = 0.0
var _dead_left: float = 0.0
var _dead: bool = false
var _flash_left: float = 0.0
var _spawn_position: Vector2
## Lado preferido ao contornar obstáculos (1 ou -1).
var _turn_bias: float = 1.0

@onready var _visual: Node2D = $Visual
@onready var _body: Polygon2D = $Visual/Body
@onready var _shadow: Polygon2D = $Shadow
@onready var _body_color: Color = _body.color


func _ready() -> void:
	add_to_group("enemies")
	_spawn_position = global_position
	health = max_health
	_visual.scale = Vector2.ONE * visual_scale
	_turn_bias = 1.0 if randf() < 0.5 else -1.0


func is_alive() -> bool:
	return not _dead


func is_airborne() -> bool:
	return _air_left > 0.0


## Se está atacando agora (investida etc.); passar por ele assim conta como desvio.
func is_dangerous() -> bool:
	return false


## Devolve true se o golpe valeu (false: já morto ou defendido).
func take_hit(damage: int, push: Vector2) -> bool:
	if _dead:
		return false
	health -= damage
	_flash_left = 0.1
	_stun_left = stun_time
	velocity = push
	Effects.squash(_body, push, hit_stretch, hit_stretch_time)
	_on_interrupted()
	if is_airborne():
		# Mantém o inimigo no alto para continuar o combo.
		_start_air(juggle_time, maxf(_visual_height(), launch_height * 0.5))
	if health <= 0:
		_die()
	return true


## Guarda o inimigo fora do jogo (arena ainda não começou), inteiro e no lugar de origem.
func make_dormant() -> void:
	_revive()
	velocity = Vector2.ZERO
	_air_left = 0.0
	_flash_left = 0.0
	remove_from_group("enemies")
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


## Entra em jogo, parado por `stun` segundos. Em arena, quem morre não volta.
func wake(stun: float) -> void:
	revive_time = 0.0
	_stun_left = stun
	add_to_group("enemies")
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	reset_physics_interpolation()


## Joga para cima e para a frente.
func launch(damage: int, push: Vector2) -> bool:
	var hit := take_hit(damage, push)
	if hit and not _dead:
		_start_air(launch_time, launch_height)
	return hit


func _start_air(time: float, peak: float) -> void:
	_air_total = time
	_air_left = time
	_air_peak = peak


func _visual_height() -> float:
	return -_visual.position.y


func _physics_process(delta: float) -> void:
	if _dead:
		_dead_left -= delta
		_visual.scale = _visual.scale.move_toward(Vector2.ZERO, delta * 6.0)
		if revive_time > 0.0 and _dead_left <= 0.0:
			_revive()
		return

	_flash_left = maxf(_flash_left - delta, 0.0)
	var height := 0.0
	if is_airborne():
		_air_left -= delta
		var progress := clampf(1.0 - _air_left / _air_total, 0.0, 1.0)
		height = sin(progress * PI) * _air_peak
		velocity = velocity.move_toward(Vector2.ZERO, 60.0 * delta)
		move_and_slide()
		if _air_left <= 0.0:
			height = 0.0
			_stun_left = stun_time
	elif _stun_left > 0.0:
		_stun_left -= delta
		velocity = velocity.move_toward(Vector2.ZERO, knockback_friction * delta)
		move_and_slide()
	else:
		_behave(delta)
	if not is_airborne():
		height = _rest_height()

	# No chão sobre um buraco, cai. Lançar inimigos neles funciona.
	if not is_airborne() and not is_flying() and is_over_hole(global_position):
		health = 0
		_die(true)
	_visual.position.y = move_toward(_visual.position.y, -height, 220.0 * delta)
	var shown := flash_color if _flash_left > 0.0 else _current_color()
	_body.color = shown
	var active := _flash_left > 0.0 or not shown.is_equal_approx(_body_color)
	feedback_color = shown if active else Color(0.0, 0.0, 0.0, 0.0)


## Voando por conta própria: não cai em buracos.
func is_flying() -> bool:
	return false


## Pose fixa do sprite neste instante ("pre_dash", "defend"...); vazio = anda/para normalmente.
func pose() -> String:
	return ""


## Altura atual do corpo acima do chão (pulo, lançamento).
func visual_height() -> float:
	return -_visual.position.y


## Sem controle: tomando um golpe ou no ar.
func is_stunned() -> bool:
	return _stun_left > 0.0 or is_airborne()


## Altura do corpo quando não foi lançado.
func _rest_height() -> float:
	return 0.0


## Onde o player estará daqui a `time` segundos se continuar como está.
func predict_player(time: float, max_lead: float = 80.0) -> Vector2:
	var player := get_player()
	if player == null:
		return global_position
	return player.global_position + (player.velocity * time).limit_length(max_lead)


## Se não há parede entre o inimigo e o ponto.
func has_line_of_sight(point: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, point, WALL_MASK)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Se dá para andar em linha reta até o ponto, sem parede nem buraco.
func has_clear_path(point: Vector2) -> bool:
	if not has_line_of_sight(point):
		return false
	var offset := point - global_position
	return not _hole_ahead(offset.normalized(), offset.length())


## Direção mais próxima da desejada que não leva a uma parede ou buraco (ZERO = encurralado).
## Ao contornar, insiste no mesmo lado, para não ficar indo e voltando na quina.
func steer(direction: Vector2, look_ahead: float = 18.0) -> Vector2:
	if direction == Vector2.ZERO:
		return Vector2.ZERO
	var wanted := direction.normalized()
	if _is_open(wanted, look_ahead):
		return wanted
	for side: float in [_turn_bias, -_turn_bias]:
		for degrees: float in [30.0, 60.0, 90.0, 120.0]:
			var candidate := wanted.rotated(deg_to_rad(degrees) * side)
			if _is_open(candidate, look_ahead):
				_turn_bias = side
				return candidate
	return Vector2.ZERO


func _is_open(direction: Vector2, distance: float) -> bool:
	if _hole_ahead(direction, maxf(distance, radius + 4.0)):
		return false
	return not test_move(global_transform, direction * distance)


## Empurrão suave para longe dos outros inimigos, para não se empilharem.
func separation(distance: float = 20.0) -> Vector2:
	var away := Vector2.ZERO
	for node in get_tree().get_nodes_in_group("enemies"):
		var other := node as Enemy
		if other == self or not other.is_alive():
			continue
		var offset := global_position - other.global_position
		var length := offset.length()
		if length > 0.01 and length < distance:
			away += offset / length * (1.0 - length / distance)
	return away


## Comportamento de cada tipo.
func _behave(_delta: float) -> void:
	pass


## Chamado quando um golpe interrompe o que o inimigo fazia.
func _on_interrupted() -> void:
	pass


func _current_color() -> Color:
	return _body_color


func get_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


## Anda sem entrar em buracos por conta própria.
func walk(motion: Vector2) -> void:
	if motion != Vector2.ZERO and _hole_ahead(motion.normalized(), radius + 4.0):
		motion = Vector2.ZERO
	velocity = motion
	move_and_slide()


## Se há buraco no trecho à frente. Testa de 2 em 2 px, para não cortar quinas; os
## mesmos pontos valem para `walk` e `steer`, senão um libera o que o outro recusa.
func _hole_ahead(direction: Vector2, distance: float) -> bool:
	var length := 2.0
	while length <= distance:
		if is_over_hole(global_position + direction * length):
			return true
		length += 2.0
	return false


func is_over_hole(point: Vector2) -> bool:
	if BridgeFloor.is_void(point):
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = HOLE_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


## `fell`: caiu num buraco; aí só encolhe, sem explosão.
func _die(fell: bool = false) -> void:
	if not fell:
		# Na cor do corpo, saindo da altura em que estava (pode ter morrido no ar).
		Effects.burst(get_parent(), _visual.global_position, _body_color, death_amount,
				death_speed, Vector2.ZERO, 180.0, death_lifetime, death_size)
	died_airborne = is_airborne()
	_dead = true
	_dead_left = revive_time
	_air_left = 0.0
	velocity = Vector2.ZERO
	_shadow.visible = false
	($CollisionShape2D as CollisionShape2D).set_deferred("disabled", true)
	died.emit()


func _revive() -> void:
	_dead = false
	health = max_health
	_stun_left = 0.5
	global_position = _spawn_position
	reset_physics_interpolation()
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE * visual_scale
	_shadow.visible = true
	($CollisionShape2D as CollisionShape2D).set_deferred("disabled", false)
	_on_interrupted()
