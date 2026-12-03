@tool
extends StaticBody2D
## Parede de névoa negra: visual (shader) + colisão, tudo configurado por aqui.
## Ajuste `size` e `side` no Inspector. O centro do nó é o centro da parede (igual ao Wall).
## A colisão fica onde a névoa já está densa; as línguas que avançam além dela são só visual.

enum Side { RIGHT, LEFT, DOWN, UP }

## Tamanho da área de névoa (px).
@export var size: Vector2 = Vector2(160.0, 180.0):
	set(value):
		size = value
		_refresh()

## Lado do retângulo onde a névoa fica (a borda visível fica no lado oposto).
@export var side: Side = Side.RIGHT:
	set(value):
		side = value
		_refresh()

## Distância do lado aberto até a borda média da névoa (px). Mantenha >= ~60
## para as línguas de névoa não baterem no limite do retângulo.
@export var edge_offset: float = 60.0:
	set(value):
		edge_offset = value
		_refresh()

## Material base (ajuste cores e formas nele). Cada parede usa uma cópia própria.
@export var fog_material: ShaderMaterial:
	set(value):
		fog_material = value
		_refresh()

## Seed do desenho da borda. Com `seed_from_position` ligado é calculada pela posição.
@export var fog_seed: float = 0.0:
	set(value):
		fog_seed = value
		_refresh()
## Cada parede ganha uma borda diferente, de forma estável (depende da posição).
@export var seed_from_position: bool = true:
	set(value):
		seed_from_position = value
		_refresh()
## Liga/desliga a colisão da parede.
@export var solid: bool = true:
	set(value):
		solid = value
		_refresh()

var _material: ShaderMaterial

@onready var _visual: ColorRect = $Visual
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_refresh()


func _notification(what: int) -> void:
	# No editor, a posição muda a seed automática.
	if what == NOTIFICATION_TRANSFORM_CHANGED and Engine.is_editor_hint():
		_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	set_notify_transform(Engine.is_editor_hint())

	_visual.position = -size / 2.0
	_visual.size = size

	if fog_material != null:
		# Cópia própria: rect_size, lado e seed são diferentes em cada parede.
		_material = fog_material.duplicate() as ShaderMaterial
		_material.set_shader_parameter("rect_size", size)
		_material.set_shader_parameter("fog_side", int(side))
		_material.set_shader_parameter("edge_offset", edge_offset)
		_material.set_shader_parameter("seed", _compute_seed())
		_visual.material = _material

	_update_collision()


func _compute_seed() -> float:
	if not seed_from_position:
		return fog_seed
	return fmod(absf(global_position.x * 0.37 + global_position.y * 0.91) + fog_seed, 100.0)


func _update_collision() -> void:
	_shape.disabled = not solid
	var fringe := 26.0
	if fog_material != null:
		var value: Variant = fog_material.get_shader_parameter("fringe_width")
		if value != null:
			fringe = float(value)

	# Trecho entre o lado aberto e o ponto onde a névoa já está densa não tem colisão.
	var skip := edge_offset + fringe * 0.5
	var shape := RectangleShape2D.new()
	var half := size / 2.0
	match side:
		Side.RIGHT, Side.LEFT:
			var length := maxf(size.x - skip, 1.0)
			shape.size = Vector2(length, size.y)
			var x := half.x - length / 2.0
			_shape.position = Vector2(x if side == Side.RIGHT else -x, 0.0)
		_:
			var length := maxf(size.y - skip, 1.0)
			shape.size = Vector2(size.x, length)
			var y := half.y - length / 2.0
			_shape.position = Vector2(0.0, y if side == Side.DOWN else -y)
	_shape.shape = shape
