class_name EyeSprite
extends Sprite2D
## Olho voador (`assets/sprites/enemies/fly_eye.png`, um quadro só). A animação é feita aqui:
## levita (sobe e desce), balança de leve, olha para o player e deixa um rastro enquanto voa.
## Fica em `Visual/Body`: o piscar, a altura do voo e a morte continuam vindo do Enemy.

const FLASH_SHADER := preload("res://resources/sprite_flash.gdshader")

@export_group("Levitar")
@export var bob_height: float = 1.6
@export var bob_speed: float = 4.0
## Inclinação máxima (graus) acompanhando o movimento lateral.
@export var tilt_degrees: float = 12.0
## Quanto o olho desliza em direção ao player (pixels).
@export var look_amount: float = 1.0

@export_group("Rastro")
@export var trail_color: Color = Color(1.0, 0.55, 0.15)
## Distância entre uma cópia e a próxima.
@export var trail_spacing: float = 6.0
@export var trail_lifetime: float = 0.35
@export_range(0.0, 1.0) var trail_alpha: float = 0.55
@export_range(0.0, 1.0) var trail_tint: float = 0.8
@export_range(0.2, 1.0) var trail_shrink: float = 0.45
## Abaixo desta velocidade não deixa rastro.
@export var trail_min_speed: float = 25.0

var _enemy: Enemy
var _time: float = randf() * TAU
var _anchor: Vector2
var _base_position: Vector2


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_enemy = _find_enemy()
	_base_position = position
	var shader := ShaderMaterial.new()
	shader.shader = FLASH_SHADER
	material = shader
	_anchor = global_position


func _find_enemy() -> Enemy:
	var node := get_parent()
	while node and not node is Enemy:
		node = node.get_parent()
	return node as Enemy


func _process(delta: float) -> void:
	if _enemy == null:
		return
	_time += delta
	var flying := _enemy.is_flying()
	# Pousado não levita.
	var bob := sin(_time * bob_speed) * bob_height if flying else 0.0
	var look := Vector2.ZERO
	var player := _enemy.get_player()
	if player:
		look = (player.global_position - _enemy.global_position).limit_length(30.0) / 30.0 * look_amount
	position = _base_position + Vector2(look.x, bob + look.y * 0.5)
	rotation = deg_to_rad(clampf(_enemy.velocity.x / 120.0, -1.0, 1.0) * tilt_degrees)
	_update_feedback()
	_update_trail(flying)


func _update_feedback() -> void:
	var feedback := _enemy.feedback_color
	var shader := material as ShaderMaterial
	if feedback.a <= 0.0:
		shader.set_shader_parameter("amount", 0.0)
		return
	shader.set_shader_parameter("flash_color", feedback)
	shader.set_shader_parameter("amount", 1.0 if feedback.is_equal_approx(_enemy.flash_color) else 0.75)


func _update_trail(flying: bool) -> void:
	if not flying or not _enemy.is_alive() or _enemy.velocity.length() < trail_min_speed:
		_anchor = global_position
		return
	var spacing := maxf(trail_spacing, 1.0)
	while global_position.distance_to(_anchor) >= spacing:
		_anchor = _anchor.move_toward(global_position, spacing)
		_spawn_ghost(_anchor)


func _spawn_ghost(at: Vector2) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_scale = global_scale
	ghost.global_rotation = global_rotation
	var shader := ShaderMaterial.new()
	shader.shader = FLASH_SHADER
	shader.set_shader_parameter("flash_color", trail_color)
	shader.set_shader_parameter("amount", trail_tint)
	ghost.material = shader
	ghost.modulate.a = trail_alpha
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ghost.add_to_group("trail")
	var parent := _enemy.get_parent()
	parent.add_child(ghost)
	parent.move_child(ghost, _enemy.get_index())
	ghost.global_position = at
	var tween := ghost.create_tween()
	tween.set_parallel()
	tween.tween_property(ghost, "modulate:a", 0.0, trail_lifetime)
	tween.tween_property(ghost, "scale", ghost.scale * trail_shrink, trail_lifetime)
	tween.chain().tween_callback(ghost.queue_free)
