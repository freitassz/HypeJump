extends Control
## Vida do player em ícones (losangos). O ícone perdido dá um pulo e pisca.

## Se vazio, procura o player pelo grupo "player".
@export var player: Player
@export var icon_size: float = 7.0
@export var spacing: float = 10.0
@export var full_color: Color = Color(1.0, 0.45, 0.6)
@export var empty_color: Color = Color(0.1, 0.1, 0.2, 0.6)
@export var outline_color: Color = Color(1.0, 1.0, 1.0, 0.8)
## Duração do pulo do ícone ao perder vida.
@export var pop_time: float = 0.3
## Escala máxima do ícone no pulo.
@export var pop_scale: float = 1.7

var _shown: int = 0
var _max: int = 0
## Tempo restante do pulo de cada ícone.
var _pop_left: Array[float] = []


func _ready() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	_max = player.max_health
	_shown = player.health if player.health > 0 else player.max_health
	_pop_left.resize(_max)
	_pop_left.fill(0.0)
	player.damaged.connect(_on_health_changed)
	player.respawned.connect(func() -> void: _on_health_changed(player.health))


func _on_health_changed(health: int) -> void:
	for i in range(health, _shown):
		if i >= 0 and i < _max:
			_pop_left[i] = pop_time
	_shown = clampi(health, 0, _max)
	queue_redraw()


func _process(delta: float) -> void:
	var animating := false
	for i in _pop_left.size():
		if _pop_left[i] > 0.0:
			# Tempo real: o ícone anima mesmo durante a pausa do acerto.
			_pop_left[i] = maxf(_pop_left[i] - delta / maxf(Engine.time_scale, 0.01), 0.0)
			animating = true
	if animating:
		queue_redraw()


func _draw() -> void:
	var half := icon_size * 0.5
	for i in _max:
		var center := Vector2(half + i * spacing, half)
		var icon_scale := 1.0
		var color := full_color if i < _shown else empty_color
		if _pop_left[i] > 0.0:
			var t := 1.0 - _pop_left[i] / pop_time
			icon_scale = lerpf(pop_scale, 1.0, t)
			# Começa branco e escurece até vazio.
			color = Color.WHITE.lerp(empty_color, t)
			center.y -= sin(t * PI) * 3.0
		var points := _diamond(center, half * icon_scale)
		draw_colored_polygon(points, color)
		points.append(points[0])
		draw_polyline(points, outline_color, 1.0)


func _diamond(center: Vector2, radius: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0)])
