@tool
class_name ArenaZone
extends Node2D
## Arena: ao entrar, fecha os portões e solta os inimigos em ondas.
## Cada filho direto é uma onda, na ordem, e guarda os seus inimigos.
## Limpar tudo abre os portões. Morrer lá dentro reinicia a arena.

signal started
signal cleared

enum State { IDLE, FIGHTING, CLEARED }

## Área que dispara a arena. Deixe uma folga em relação aos portões.
@export var size: Vector2 = Vector2(320.0, 180.0):
	set(value):
		size = value
		queue_redraw()
## Portões abertos até a luta começar.
@export var entry_gates: Array[Gate] = []
## Portões fechados até a arena ser limpa.
@export var exit_gates: Array[Gate] = []
## Barreiras de fogo acesas só durante a luta (prendem o player na arena).
@export var barriers: Array[FireBarrier] = []
## Pausa entre uma onda e a próxima.
@export var wave_delay: float = 0.8
## Tempo em que o inimigo recém-chegado fica parado.
@export var spawn_stun: float = 0.7
@export var spawn_color: Color = Color(1.0, 0.55, 0.35)

@export_group("Volta rápida")
## Morrer na luta volta direto para dentro da arena e recomeça (para bosses).
@export var instant_retry: bool = false
## Onde o player reaparece, relativo à arena (dentro da área de disparo).
@export var retry_offset: Vector2 = Vector2.ZERO
@export var retry_stun: float = 0.7

var state: State = State.IDLE

var _waves: Array[Array] = []
var _wave: int = -1
var _wave_wait: float = 0.0
var _player: Player
var _retrying: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for holder in get_children():
		var wave: Array[Enemy] = []
		for child in holder.get_children():
			if child is Enemy:
				wave.append(child)
		if not wave.is_empty():
			_waves.append(wave)
	_reset.call_deferred()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
		_player.died.connect(_on_player_died)
	match state:
		State.IDLE:
			var inside := Rect2(-size / 2.0, size).has_point(to_local(_player.global_position))
			if inside and _player.state != Player.State.FALL:
				_start()
		State.FIGHTING:
			_process_fight(delta)


func _start() -> void:
	state = State.FIGHTING
	_set_gates(entry_gates, true)
	_set_gates(exit_gates, true)
	_set_barriers(true)
	_wave = -1
	_wave_wait = 0.0
	started.emit()


func _process_fight(delta: float) -> void:
	if _wave >= 0:
		for enemy: Enemy in _waves[_wave]:
			if enemy.is_alive():
				return
	if _wave + 1 >= _waves.size():
		_clear()
		return
	# A primeira onda entra na hora; as outras esperam um pouco.
	if _wave >= 0:
		_wave_wait += delta
		if _wave_wait < wave_delay:
			return
	_wave += 1
	_wave_wait = 0.0
	for enemy: Enemy in _waves[_wave]:
		enemy.wake(retry_stun if _retrying else spawn_stun)
		Effects.burst(get_parent(), enemy.global_position, spawn_color, 10, 60.0)


func _clear() -> void:
	state = State.CLEARED
	_set_gates(entry_gates, false)
	_set_gates(exit_gates, false)
	_set_barriers(false)
	_remove_projectiles()
	cleared.emit()


func _reset() -> void:
	state = State.IDLE
	_set_gates(entry_gates, false)
	_set_gates(exit_gates, true)
	_set_barriers(false)
	for wave in _waves:
		for enemy: Enemy in wave:
			enemy.make_dormant()


func _on_player_died() -> void:
	if state == State.FIGHTING:
		_remove_projectiles()
		if instant_retry:
			# Ainda antes de o player voltar: ele já reaparece aqui.
			_retrying = true
			_player.set_checkpoint(to_global(retry_offset))
		# Adiado: a morte costuma acontecer no meio do passo de física de um inimigo.
		_reset.call_deferred()


func _set_gates(gates: Array[Gate], closed: bool) -> void:
	for gate in gates:
		if gate:
			gate.closed = closed


func _set_barriers(on: bool) -> void:
	for barrier in barriers:
		if barrier:
			barrier.active = on


func _remove_projectiles() -> void:
	for shot in get_tree().get_nodes_in_group("enemy_projectiles"):
		shot.queue_free()


func _draw() -> void:
	# Contorno só no editor, para posicionar a área.
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size / 2.0, size), spawn_color, false, 1.0)
