class_name GameCamera
extends Camera2D
## Câmera do player: olha à frente do movimento e da mira, e treme nos impactos.
## Mexe só no `offset`; a posição continua suavizada e em modo de física.

@export_group("Zoom")
## Aproximação da câmera (1 = a tela de 320x180 inteira). Escala o mundo todo igual, então
## os pixels continuam consistentes e nenhuma distância do jogo muda; só se vê menos mapa.
## 1,5 mostra ~213x120 e 2 mostra 160x90 do mundo.
@export_range(1.0, 3.0, 0.05) var view_zoom: float = 1.2

@export_group("Olhar à frente")
## Deslocamento máximo na direção do movimento (px).
@export var move_lookahead: float = 20.0
## Velocidade em que o deslocamento do movimento chega ao máximo.
@export var lookahead_full_speed: float = 300.0
## Deslocamento máximo na direção da mira (px).
@export var aim_lookahead: float = 12.0
## Rapidez com que o deslocamento acompanha (maior = mais rápido).
@export var lookahead_smoothing: float = 4.0

@export_group("Tremor")
## Multiplicador geral do tremor (0 desliga).
@export_range(0.0, 2.0) var shake_intensity: float = 1.0
## Deslocamento máximo com tremor cheio (px).
@export var max_shake: float = 4.0
## Quanto do tremor some por segundo.
@export var shake_decay: float = 2.5
## Frequência do ruído do tremor.
@export var shake_frequency: float = 30.0
@export_subgroup("Força por evento (0 a 1)")
@export var shake_finisher: float = 0.7
@export var shake_launch: float = 0.65
@export var shake_kill: float = 0.5
@export var shake_damage: float = 0.85
## Impacto do Hyper Jump (o mais forte).
@export var shake_super: float = 1.0

var _trauma: float = 0.0
var _lookahead: Vector2 = Vector2.ZERO
var _noise_time: float = 0.0
var _noise := FastNoiseLite.new()

@onready var _player: Player = get_parent() as Player
@onready var _combat: Combat = _player.get_node_or_null("Combat") as Combat if _player else null


func _ready() -> void:
	zoom = Vector2.ONE * view_zoom
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.seed = randi()
	# A frequência do tremor vem de `shake_frequency`; o ruído anda 1 unidade por passo.
	_noise.frequency = 1.0
	if _player:
		_player.damaged.connect(func(_health: int) -> void: shake(shake_damage))
		_player.respawned.connect(_on_respawned)
		_player.super_landed.connect(func(_at: Vector2) -> void: shake(shake_super))
	if _combat:
		_combat.hit_landed.connect(_on_hit_landed)


## Soma tremor (0 a 1). Vários impactos juntos acumulam até o máximo.
func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func _physics_process(delta: float) -> void:
	_lookahead = _lookahead.lerp(_target_lookahead(), 1.0 - exp(-lookahead_smoothing * delta))

	_trauma = maxf(_trauma - shake_decay * delta, 0.0)
	_noise_time += delta * shake_frequency
	var shake_offset := Vector2.ZERO
	if _trauma > 0.0 and shake_intensity > 0.0:
		var strength := max_shake * shake_intensity * _trauma * _trauma
		# O ruído raramente passa de 0,5; dobrar faz o pico chegar perto de `strength`.
		var direction := Vector2(
			_noise.get_noise_2d(_noise_time, 0.0),
			_noise.get_noise_2d(0.0, _noise_time)) * 2.0
		shake_offset = direction.limit_length(1.0) * strength
	offset = _lookahead + shake_offset


func _target_lookahead() -> Vector2:
	if _player == null:
		return Vector2.ZERO
	var move := _player.velocity / maxf(lookahead_full_speed, 1.0)
	if move.length() > 1.0:
		move = move.normalized()
	return move * move_lookahead + _aim_pull() * aim_lookahead


## Mira de -1 a 1. Usa a posição do mouse na tela (não no mundo) para não
## realimentar o próprio deslocamento da câmera. No controle, só o analógico direito.
func _aim_pull() -> Vector2:
	if _combat and _combat.using_pad:
		return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var half := get_viewport_rect().size * 0.5
	if half.x <= 0.0 or half.y <= 0.0:
		return Vector2.ZERO
	var pull := (get_viewport().get_mouse_position() - half) / half
	return pull.limit_length(1.0)


func _on_hit_landed(enemy: Enemy, kind: Combat.HitKind) -> void:
	match kind:
		Combat.HitKind.FINISHER:
			shake(shake_finisher)
		Combat.HitKind.LAUNCH:
			shake(shake_launch)
	if not enemy.is_alive():
		shake(shake_kill)


func _on_respawned() -> void:
	_lookahead = Vector2.ZERO
	_trauma = 0.0
