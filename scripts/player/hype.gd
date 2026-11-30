class_name Hype
extends Node
## Barra de Hype: sobe com velocidade, acertos, mortes e desvios; cai parado.
## Dividida em níveis. Um nível completo fica travado: ficar parado não o esvazia.
## Serve só para os poderes (sem bônus passivo).

signal changed(value: float)

@export var max_value: float = 100.0
@export var levels: int = 3

@export_group("Ganho por velocidade")
## Abaixo disto não ganha nada.
@export var speed_min: float = 120.0
## Velocidade em que o ganho chega ao máximo.
@export var speed_full: float = 300.0
@export var speed_gain_min: float = 8.0
@export var speed_gain_max: float = 20.0

@export_group("Ganho por acerto")
@export var gain_combo: float = 4.0
@export var gain_finisher: float = 8.0
@export var gain_launch: float = 6.0
@export var gain_dash: float = 5.0
@export var gain_kunai: float = 2.0
@export var gain_kill: float = 6.0
## Devolver um projétil com a katana.
@export var gain_deflect: float = 8.0
## Somado ao matar um inimigo que estava no ar.
@export var gain_air_kill: float = 10.0

@export_group("Desvio")
## Dash atravessando projétil ou investida, ou pulo alto por cima dela.
@export var gain_dodge: float = 8.0
## Distância que conta como "passar por" algo perigoso.
@export var dodge_radius: float = 12.0

@export_group("Perda")
## Abaixo desta velocidade conta como parado.
@export var idle_speed: float = 40.0
## Tempo parado até começar a cair.
@export var idle_delay: float = 1.0
@export var idle_drain: float = 15.0
## Perda ao levar dano (pode destravar um nível).
@export var damage_loss: float = 20.0

var value: float = 0.0

var _idle_time: float = 0.0
## Coisas já desviadas, para cada uma contar uma vez só.
var _dodged: Array[Node] = []

@onready var _player: Player = get_parent() as Player
@onready var _combat: Combat = _player.get_node_or_null("Combat") as Combat


func _ready() -> void:
	_player.damaged.connect(func(_health: int) -> void: add(-damage_loss))
	if _combat:
		_combat.hit_landed.connect(_on_hit_landed)
		_combat.projectile_deflected.connect(func(_at: Vector2) -> void: add(gain_deflect))


func level_size() -> float:
	return max_value / float(levels)


## Níveis completos (0 a `levels`).
func full_levels() -> int:
	return floori(value / level_size() + 0.0001)


func is_full() -> bool:
	return value >= max_value - 0.0001


## Gasta `amount` se houver; devolve se conseguiu.
func spend(amount: float) -> bool:
	if value + 0.0001 < amount:
		return false
	add(-amount)
	return true


func add(amount: float) -> void:
	var next := clampf(value + amount, 0.0, max_value)
	if not is_equal_approx(next, value):
		value = next
		changed.emit(value)


func _physics_process(delta: float) -> void:
	# Durante o Hyper Jump a barra fica parada (acabou de ser gasta).
	if _player.state == Player.State.SUPER or _player.state == Player.State.FALL:
		return
	var speed := _player.velocity.length()
	if speed >= speed_min:
		var t := clampf((speed - speed_min) / maxf(speed_full - speed_min, 1.0), 0.0, 1.0)
		add(lerpf(speed_gain_min, speed_gain_max, t) * delta)

	if speed < idle_speed:
		_idle_time += delta
	else:
		_idle_time = 0.0
	if _idle_time > idle_delay:
		# Cai só até o último nível completo.
		var floor_value := full_levels() * level_size()
		if value > floor_value:
			add(-minf(idle_drain * delta, value - floor_value))

	_check_dodges()


## Passar perto de um projétil ou de uma investida sem poder ser atingido
## (em dash ou no alto do pulo) conta como desvio.
func _check_dodges() -> void:
	if _player.state == Player.State.GROUND:
		_dodged.clear()
		return
	if _player.can_be_hit() or _player.state == Player.State.WALL:
		return
	var threats: Array[Node] = []
	threats.append_array(get_tree().get_nodes_in_group("enemy_projectiles"))
	for node in get_tree().get_nodes_in_group("enemies"):
		if (node as Enemy).is_dangerous():
			threats.append(node)
	for threat: Node2D in threats:
		if _dodged.has(threat):
			continue
		if threat.global_position.distance_to(_player.global_position) <= dodge_radius:
			_dodged.append(threat)
			add(gain_dodge)


func _on_hit_landed(enemy: Enemy, kind: Combat.HitKind) -> void:
	# Os poderes não enchem a barra.
	if kind == Combat.HitKind.WAVE or kind == Combat.HitKind.SUPER:
		return
	var gains := [gain_combo, gain_finisher, gain_launch, gain_dash, gain_kunai]
	var amount: float = gains[kind]
	if not enemy.is_alive():
		amount += gain_kill
		if enemy.died_airborne:
			amount += gain_air_kill
	add(amount)
