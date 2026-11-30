extends Enemy
## Atirador: rodeia mantendo distância, antecipa o tiro, solta leques e salta para longe.

@export var move_speed: float = 50.0
@export var near_distance: float = 90.0
@export var far_distance: float = 140.0
@export var shot_interval: float = 1.7
@export var windup_time: float = 0.4
@export var shot_speed: float = 100.0

@export_group("IA")
## Quanto da velocidade do player entra na mira (0 mira onde ele está, 1 antecipa tudo).
@export_range(0.0, 1.0) var aim_lead: float = 0.7
## A cada tantos tiros vem um leque (0 desliga).
@export var spread_every: int = 3
@export var spread_degrees: float = 18.0
@export var spread_warn_color: Color = Color(1.0, 0.6, 0.15)
## Player mais perto que isto faz o atirador saltar para longe.
@export var panic_distance: float = 45.0
@export var hop_speed: float = 190.0
@export var hop_time: float = 0.25
@export var hop_height: float = 10.0
@export var hop_cooldown: float = 2.5

var _shot_left: float = 1.0
var _shots: int = 0
var _hop_left: float = 0.0
var _hop_wait: float = 0.0
var _hop_direction: Vector2 = Vector2.ZERO
## Sentido em que rodeia o player.
var _side: float = 1.0


func _ready() -> void:
	super()
	_side = 1.0 if randf() < 0.5 else -1.0


func _behave(delta: float) -> void:
	var player := get_player()
	if player == null:
		return
	_hop_wait = maxf(_hop_wait - delta, 0.0)
	if _hop_left > 0.0:
		_hop_left -= delta
		walk(_hop_direction * hop_speed)
		return
	var offset := player.global_position - global_position
	if offset.length() > detection_range:
		walk(Vector2.ZERO)
		return
	if offset.length() < panic_distance and _hop_wait <= 0.0 and _start_hop(-offset):
		return
	var sight := has_line_of_sight(player.global_position)
	# Sem visão do alvo, não carrega o tiro: procura um ângulo.
	if sight or _shot_left <= windup_time:
		_shot_left -= delta
	if _shot_left <= windup_time:
		walk(Vector2.ZERO)
	else:
		_reposition(offset, sight)
	if _shot_left <= 0.0:
		_volley()
		_shot_left = shot_interval


## Afasta, aproxima ou rodeia, conforme a distância.
func _reposition(offset: Vector2, sight: bool) -> void:
	var toward := offset.normalized()
	var around := toward.orthogonal() * _side
	var wanted: Vector2
	if not sight:
		wanted = around + toward * 0.4
	elif offset.length() < near_distance:
		wanted = -toward + around * 0.6
	elif offset.length() > far_distance:
		wanted = toward + around * 0.3
	else:
		wanted = around
	var direction := steer(wanted.normalized() + separation() * 1.5)
	if direction == Vector2.ZERO or direction.dot(wanted) < 0.1:
		_side = -_side
	walk(direction * move_speed)


## Salto curto para longe; devolve false se não houver para onde.
func _start_hop(away: Vector2) -> bool:
	var direction := steer(away.normalized().rotated(0.5 * _side), hop_speed * hop_time)
	if direction == Vector2.ZERO:
		return false
	_hop_direction = direction
	_hop_left = hop_time
	_hop_wait = hop_cooldown
	return true


func _rest_height() -> float:
	if _hop_left <= 0.0:
		return 0.0
	return sin(clampf(1.0 - _hop_left / hop_time, 0.0, 1.0) * PI) * hop_height


func _volley() -> void:
	_shots += 1
	var player := get_player()
	var flight := global_position.distance_to(player.global_position) / maxf(shot_speed, 1.0)
	var target := predict_player(flight * aim_lead, 110.0)
	var direction := (target - global_position).normalized()
	_shoot(direction)
	if spread_every > 0 and _shots % spread_every == 0:
		_shoot(direction.rotated(deg_to_rad(spread_degrees)))
		_shoot(direction.rotated(deg_to_rad(-spread_degrees)))


func _shoot(direction: Vector2) -> void:
	var shot := EnemyShot.new()
	shot.direction = direction
	shot.speed = shot_speed
	get_parent().add_child(shot)
	shot.global_position = global_position + direction * (radius + 3.0)
	shot.reset_physics_interpolation()


func _on_interrupted() -> void:
	_hop_left = 0.0
	_shot_left = maxf(_shot_left, windup_time + 0.4)


func _current_color() -> Color:
	if _shot_left <= windup_time and fmod(_shot_left, 0.14) > 0.07:
		# O leque avisa em outra cor.
		if spread_every > 0 and (_shots + 1) % spread_every == 0:
			return spread_warn_color
		return warn_color
	return _body_color
