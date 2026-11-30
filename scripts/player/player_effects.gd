extends Node
## Partículas e deformação do player: acerto, dash, pulo, pouso e projétil destruído.
## Só escuta sinais do `Player` e do `Combat`; não mexe em nenhum dos dois.

@export_group("Acerto")
@export var hit_amount: int = 6
@export var hit_finisher_amount: int = 12
@export var hit_speed: float = 110.0
## Abertura das faíscas em torno da direção do golpe (graus).
@export var hit_spread: float = 35.0
@export var hit_lifetime: float = 0.22
@export var hit_size: float = 1.5
@export var color_combo: Color = Color(1.0, 1.0, 1.0)
@export var color_finisher: Color = Color(1.0, 0.85, 0.35)
@export var color_launch: Color = Color(0.5, 1.0, 0.9)
@export var color_dash: Color = Color(1.0, 0.75, 0.85)
@export var color_kunai: Color = Color(0.85, 0.95, 1.0)
@export var color_wave: Color = Color(0.6, 1.0, 1.0)
@export var color_super: Color = Color(1.0, 0.9, 0.35)

@export_group("Dash")
@export var dash_amount: int = 8
@export var dash_speed: float = 60.0
@export var dash_spread: float = 50.0
@export var dash_lifetime: float = 0.25
@export var dash_color: Color = Color(1.0, 1.0, 1.0, 0.8)

@export_group("Pouso")
@export var land_amount: int = 10
@export var land_speed: float = 45.0
@export var land_lifetime: float = 0.25
@export var land_color: Color = Color(0.85, 0.85, 0.95, 0.8)

@export_group("Projétil destruído")
@export var shot_amount: int = 6
@export var shot_speed: float = 70.0
@export var shot_color: Color = Color(1.0, 0.6, 0.15)

@export_group("Hyper Jump")
@export var super_amount: int = 28
@export var super_speed: float = 140.0
@export var super_lifetime: float = 0.45
@export var super_size: float = 2.0
@export var super_squash: float = 0.4

@export_group("Deformação do player")
@export var squash_enabled: bool = true
## Estica para cima ao pular.
@export var jump_stretch: float = 0.2
## Achata ao pousar.
@export var land_squash: float = 0.25
## Estica na direção do dash.
@export var dash_stretch: float = 0.3
@export var squash_time: float = 0.15

@onready var _player: Player = get_parent() as Player
@onready var _combat: Combat = _player.get_node_or_null("Combat") as Combat
@onready var _body: Node2D = _player.get_node("Visual/Body")


func _ready() -> void:
	_player.dash_started.connect(_on_dash_started)
	_player.landed.connect(_on_landed)
	_player.jumped.connect(_on_jumped)
	_player.super_landed.connect(_on_super_landed)
	if _combat:
		_combat.hit_landed.connect(_on_hit_landed)
		_combat.projectile_destroyed.connect(_on_projectile_destroyed)
		_combat.projectile_deflected.connect(_on_projectile_destroyed)


func _world() -> Node:
	return _player.get_parent()


func _on_hit_landed(enemy: Enemy, kind: Combat.HitKind) -> void:
	var direction := enemy.global_position - _player.global_position
	if kind == Combat.HitKind.LAUNCH:
		# O golpe para cima joga as faíscas para o alto (para cima na tela).
		direction = Vector2.UP
	var color: Color = [color_combo, color_finisher, color_launch, color_dash, color_kunai,
			color_wave, color_super][kind]
	var amount := hit_finisher_amount if kind == Combat.HitKind.FINISHER else hit_amount
	Effects.burst(_world(), enemy.global_position, color, amount, hit_speed,
			direction, hit_spread, hit_lifetime, hit_size)


func _on_dash_started() -> void:
	# Nuvem para trás, no ponto de partida.
	Effects.burst(_world(), _player.global_position, dash_color, dash_amount, dash_speed,
			-_player.get_dash_direction(), dash_spread, dash_lifetime)
	_squash(_player.get_dash_direction(), dash_stretch)


func _on_jumped() -> void:
	_squash(Vector2.UP, jump_stretch)


func _on_landed() -> void:
	# Anel de poeira nos pés (a sombra fica 5 px abaixo do centro).
	Effects.burst(_world(), _player.global_position + Vector2(0, 5), land_color, land_amount,
			land_speed, Vector2.ZERO, 180.0, land_lifetime)
	# Achatar na vertical = esticar negativo para cima.
	_squash(Vector2.UP, -land_squash)


func _on_super_landed(at: Vector2) -> void:
	# Anel grande de impacto, mais um achatado forte.
	Effects.burst(_world(), at + Vector2(0, 5), color_super, super_amount, super_speed,
			Vector2.ZERO, 180.0, super_lifetime, super_size)
	_squash(Vector2.UP, -super_squash)


func _squash(direction: Vector2, amount: float) -> void:
	if squash_enabled:
		Effects.squash(_body, direction, amount, squash_time)


func _on_projectile_destroyed(at: Vector2) -> void:
	Effects.burst(_world(), at, shot_color, shot_amount, shot_speed)
