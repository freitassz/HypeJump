class_name PlayerSprite
extends Sprite2D
## Animação do player a partir da folha `assets/sprites/player.png` (células de 12x12):
##   linha 0: queda | linha 1: pulo | linha 2: dash | linha 3: andar (5 quadros) | linha 4: parado (2 quadros)
## Regras:
## - O dash só aparece enquanto ele está NO AR. No chão, o dash usa a animação de andar.
## - No chão, a velocidade da animação de andar acompanha a velocidade do player.
## - No ar: subindo = pulo, descendo (ou sem chão) = queda.
## Fica dentro de `Visual/Body`, então a deformação e o piscar do player valem para ele.

const CELL := 12

enum Anim { IDLE, WALK, JUMP, FALL, DASH }

@export_group("Parado")
@export var idle_fps: float = 2.5
## Abaixo desta velocidade (px/s) conta como parado.
@export var idle_speed: float = 10.0

@export_group("Andar")
## Quadros por segundo quando o player está na velocidade máxima de corrida.
@export var walk_fps_at_max: float = 11.0
@export var walk_fps_min: float = 4.0
@export var walk_fps_max: float = 24.0

@export_group("Tons de estado")
## Agarrado na parede.
@export var wall_tint: Color = Color(1.0, 0.93, 0.6)
## Sem dash aéreo para usar.
@export var spent_tint: Color = Color(0.7, 0.76, 1.0)

var anim: Anim = Anim.IDLE

var _time: float = 0.0
var _rising: bool = false
var _last_height: float = 0.0
var _flip: bool = false

@onready var _player: Player = _find_player()


func _ready() -> void:
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _player:
		_player.jumped.connect(func() -> void: _rising = true)
	_show(Anim.IDLE, 0)


func _find_player() -> Player:
	var node := get_parent()
	while node and not node is Player:
		node = node.get_parent()
	return node as Player


func _process(delta: float) -> void:
	if _player == null:
		return
	_update_height_direction()
	_update_flip()
	_pick(delta)
	_update_tint()


func _update_height_direction() -> void:
	var height := _player.visual_height()
	var change := height - _last_height
	_last_height = height
	if _player.state == Player.State.GROUND:
		_rising = false
	elif absf(change) > 0.05:
		_rising = change > 0.0


func _update_flip() -> void:
	# O desenho olha para a direita; só vira com uma direção horizontal clara.
	if absf(_player.facing.x) > 0.25:
		_flip = _player.facing.x < 0.0
	flip_h = _flip


func _pick(delta: float) -> void:
	match _player.state:
		Player.State.DASH:
			if _player.is_air_dashing():
				_set_anim(Anim.DASH)
				_show(Anim.DASH, 0)
			else:
				_ground(delta)
		Player.State.AIR, Player.State.WALL, Player.State.SUPER:
			var wanted := Anim.JUMP if _rising else Anim.FALL
			_set_anim(wanted)
			_show(wanted, 0)
		Player.State.FALL:
			_set_anim(Anim.FALL)
			_show(Anim.FALL, 0)
		_:
			_ground(delta)


func _ground(delta: float) -> void:
	var speed := _player.velocity.length()
	if speed < idle_speed:
		_set_anim(Anim.IDLE)
		_time += delta * idle_fps
		_show(Anim.IDLE, int(_time) % 2)
		return
	_set_anim(Anim.WALK)
	var fps := clampf(speed / maxf(_player.max_speed, 1.0) * walk_fps_at_max, walk_fps_min, walk_fps_max)
	_time += delta * fps
	_show(Anim.WALK, int(_time) % 5)


## Troca de animação recomeça do primeiro quadro.
func _set_anim(wanted: Anim) -> void:
	if wanted != anim:
		anim = wanted
		_time = 0.0


func _show(which: Anim, frame: int) -> void:
	var cell := Vector2i.ZERO
	match which:
		Anim.FALL:
			cell = Vector2i(0, 0)
		Anim.JUMP:
			cell = Vector2i(0, 1)
		Anim.DASH:
			cell = Vector2i(0, 2)
		Anim.WALK:
			cell = Vector2i(frame, 3)
		Anim.IDLE:
			cell = Vector2i(frame, 4)
	region_rect = Rect2(cell.x * CELL, cell.y * CELL, CELL, CELL)


func _update_tint() -> void:
	if _player.state == Player.State.WALL:
		modulate = wall_tint
	elif _player.state != Player.State.GROUND and not _player.can_air_dash:
		modulate = spent_tint
	else:
		modulate = Color.WHITE
