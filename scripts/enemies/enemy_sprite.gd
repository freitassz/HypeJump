class_name EnemySprite
extends Sprite2D
## Animação de um inimigo a partir de uma folha do Aseprite (`assets/sprites/enemies/*.png`):
## uma linha por animação, uma coluna por quadro, células de 16x16.
## Mesmo sistema do player: parado quando não anda e, andando, o quadro troca mais rápido
## quanto mais rápido o inimigo vai (a investida do Bison é ele correndo).
## Fica dentro de `Visual/Body`, então a deformação ao apanhar e a morte valem para ele.
##
## Poses que dependem do estado vêm de `Enemy.pose()` ("pre_dash", "defend"); pulo e queda vêm
## da altura do corpo (salto do mago, inimigo lançado).

enum Kind { BISON, SHOOTER, GOLEM }

const CELL := 16
## Nome -> [linha, quadros]. A ordem das linhas é a de `tools/export_sprites.py`.
const ROWS := {
	Kind.BISON: {"idle": [0, 2], "walk": [1, 4], "pre_dash": [2, 1]},
	Kind.SHOOTER: {"idle": [0, 2], "walk": [1, 3], "jump": [2, 1], "fall": [3, 1]},
	Kind.GOLEM: {"idle": [0, 2], "walk": [1, 2], "defend": [2, 1]},
}
const FLASH_SHADER := preload("res://resources/sprite_flash.gdshader")

@export var kind: Kind = Kind.BISON

@export_group("Animação")
@export var idle_fps: float = 2.5
## Abaixo desta velocidade (px/s) conta como parado.
@export var idle_speed: float = 6.0
## Velocidade de referência (a de andar do inimigo) e quadros por segundo nela.
@export var ref_speed: float = 60.0
@export var walk_fps_at_ref: float = 8.0
@export var walk_fps_min: float = 3.0
@export var walk_fps_max: float = 30.0
## Inclinação alternada a cada quadro de andar (graus; 0 desliga). Gira em torno dos pés.
@export var tilt_degrees: float = 0.0

@export_group("Enfeite por cima")
## Desenho separado que acompanha o corpo (a varinha do mago). O deslocamento é a partir do
## centro da célula, olhando para a direita; vira junto com o sprite.
@export var overlay: Texture2D
@export var overlay_offset: Vector2 = Vector2(6.0, 0.0)

@export_group("Cores")
@export var warn_amount: float = 0.75

## Altura dos pés na célula, relativa ao centro (a sombra fica aí).
const FOOT := 5.0

var anim: String = "idle"

var _enemy: Enemy
var _time: float = 0.0
var _flip: bool = false
var _rising: bool = false
var _last_height: float = 0.0
var _overlay: Sprite2D
var _tops: Dictionary = {}
var _ref_top: int = 0
var _image: Image


func _ready() -> void:
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Pivô nos pés: a inclinação balança o corpo sem tirar os pés do lugar.
	position = Vector2(0.0, FOOT)
	offset = Vector2(0.0, -FOOT)
	var node := get_parent()
	while node and not node is Enemy:
		node = node.get_parent()
	_enemy = node as Enemy
	var material := ShaderMaterial.new()
	material.shader = FLASH_SHADER
	self.material = material
	if overlay:
		_overlay = Sprite2D.new()
		_overlay.texture = overlay
		_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_overlay.material = material
		add_child(_overlay)
	if texture:
		_image = texture.get_image()
	_ref_top = _top_of("idle", 0)
	_show("idle", 0)


func _process(delta: float) -> void:
	if _enemy == null or not _enemy.is_alive():
		return
	_update_height()
	_update_flip()
	_pick(delta)
	_update_feedback()


func _update_height() -> void:
	var height := _enemy.visual_height()
	var change := height - _last_height
	_last_height = height
	if height < 0.5:
		_rising = false
	elif absf(change) > 0.05:
		_rising = change > 0.0


## O desenho olha para a direita. Vira para onde anda; parado ou sem controle, para o player.
func _update_flip() -> void:
	var velocity := _enemy.velocity
	if absf(velocity.x) > 8.0 and not _enemy.is_stunned():
		_flip = velocity.x < 0.0
	else:
		var player := _enemy.get_player()
		if player and absf(player.global_position.x - _enemy.global_position.x) > 2.0:
			_flip = player.global_position.x < _enemy.global_position.x
	flip_h = _flip


func _pick(delta: float) -> void:
	var rows: Dictionary = ROWS[kind]
	var forced := _enemy.pose()
	if not forced.is_empty() and rows.has(forced):
		_set_anim(forced)
		_show(forced, 0)
		rotation = 0.0
		return
	if _enemy.visual_height() > 0.5 and rows.has("jump"):
		var wanted := "jump" if _rising else "fall"
		_set_anim(wanted)
		_show(wanted, 0)
		rotation = 0.0
		return
	var speed := _enemy.velocity.length()
	if speed < idle_speed or _enemy.is_stunned():
		_set_anim("idle")
		_time += delta * idle_fps
		_show("idle", int(_time) % int(rows["idle"][1]))
		rotation = 0.0
		return
	_set_anim("walk")
	var fps := clampf(speed / maxf(ref_speed, 1.0) * walk_fps_at_ref, walk_fps_min, walk_fps_max)
	_time += delta * fps
	var frame := int(_time) % int(rows["walk"][1])
	_show("walk", frame)
	rotation = deg_to_rad(tilt_degrees) * (1.0 if frame % 2 == 0 else -1.0)


func _set_anim(wanted: String) -> void:
	if wanted != anim:
		anim = wanted
		_time = 0.0


func _show(which: String, frame: int) -> void:
	var cell: Array = ROWS[kind][which]
	region_rect = Rect2(frame * CELL, int(cell[0]) * CELL, CELL, CELL)
	if _overlay:
		# A varinha acompanha o balanço do corpo (cada quadro começa numa altura).
		var drop := _top_of(which, frame) - _ref_top
		var side := -1.0 if _flip else 1.0
		_overlay.flip_h = _flip
		_overlay.position = Vector2(overlay_offset.x * side, overlay_offset.y + drop - FOOT)


## Primeira linha com pixel (em px dentro da célula), para alinhar o enfeite ao corpo.
func _top_of(which: String, frame: int) -> int:
	var key := "%s%d" % [which, frame]
	if _tops.has(key):
		return _tops[key]
	var top := 0
	if _image:
		var origin := Vector2i(frame * CELL, int(ROWS[kind][which][0]) * CELL)
		for y in CELL:
			var found := false
			for x in CELL:
				if _image.get_pixel(origin.x + x, origin.y + y).a > 0.0:
					found = true
					break
			if found:
				top = y
				break
	_tops[key] = top
	return top


## Piscar ao apanhar (cor cheia) e aviso antes do ataque (cor mais fraca).
func _update_feedback() -> void:
	var feedback := _enemy.feedback_color
	var shader := material as ShaderMaterial
	if feedback.a <= 0.0:
		shader.set_shader_parameter("amount", 0.0)
		return
	shader.set_shader_parameter("flash_color", feedback)
	shader.set_shader_parameter("amount", 1.0 if feedback.is_equal_approx(_enemy.flash_color) else warn_amount)
