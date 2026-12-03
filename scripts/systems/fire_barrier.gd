@tool
class_name FireBarrier
extends Node2D
## Barreira de fogo em volta de um retângulo (arena ou boss). Ligada (`active`), vira uma
## parede invisível nas 4 bordas e as chamas acendem baixinhas; perto do player elas se
## levantam e soltam faíscas. Desligada, some e não bloqueia nada.
## O centro do nó é o centro do retângulo; a parede fica do lado de FORA da borda.
## Visual: shader `fire_barrier.gdshader` (uma cópia do material por lado) + faíscas
## desenhadas aqui mesmo. A ArenaZone liga e desliga pela lista `barriers`.

## Área cercada (px). Deixe a borda em cima da borda do chão.
@export var size: Vector2 = Vector2(240.0, 160.0):
	set(value):
		size = value
		_rebuild()
		queue_redraw()
@export var active: bool = false:
	set(value):
		if value == active:
			return
		active = value
		_apply_active()
## Espessura da parede, para fora da borda (px).
@export var thickness: float = 16.0:
	set(value):
		thickness = value
		_rebuild()
## Distância da borda em que as chamas começam a se levantar (px).
@export var reveal_distance: float = 64.0
## Material base. Ajuste cores e forma nele; cada lado usa uma cópia.
@export var fire_material: ShaderMaterial = preload("res://resources/fire_barrier_material.tres"):
	set(value):
		fire_material = value
		_rebuild()

@export_group("Acender")
## Rapidez com que acende e apaga (por segundo).
@export var fade_speed: float = 3.0
## Labareda extra no instante em que liga (1 = dobra a altura).
@export var ignite_burst: float = 1.4
@export var burst_decay: float = 2.2

@export_group("Faíscas")
## Faíscas por segundo com o player encostado na borda.
@export var spark_rate: float = 70.0
## Faíscas por segundo em toda a volta, com a barreira só acesa.
@export var idle_spark_rate: float = 10.0
@export var spark_speed: float = 55.0
@export var spark_life: float = 0.7
@export var spark_colors: Array[Color] = [
	Color(1.0, 0.95, 0.7), Color(1.0, 0.68, 0.16), Color(1.0, 0.32, 0.05),
]

enum Side { TOP, BOTTOM, LEFT, RIGHT }

var _body: StaticBody2D
var _rects: Array[ColorRect] = []
var _materials: Array[ShaderMaterial] = []
var _power: float = 0.0
var _burst: float = 0.0
var _sparks: Array[Dictionary] = []
var _spark_debt: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	_rebuild()
	_apply_active()


func _rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children():
		if child == _body or child in _rects:
			remove_child(child)
			child.queue_free()
	_rects.clear()
	_materials.clear()
	_body = null

	var half := size / 2.0
	if not Engine.is_editor_hint():
		_body = StaticBody2D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		_body.add_to_group("no_wall_grab")
		for side in Side.values():
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			if side == Side.TOP or side == Side.BOTTOM:
				box.size = Vector2(size.x + thickness * 2.0, thickness)
				shape.position = Vector2(0.0, (-half.y - thickness / 2.0) if side == Side.TOP else (half.y + thickness / 2.0))
			else:
				box.size = Vector2(thickness, size.y)
				shape.position = Vector2((-half.x - thickness / 2.0) if side == Side.LEFT else (half.x + thickness / 2.0), 0.0)
			shape.shape = box
			_body.add_child(shape)
		add_child(_body)

	if fire_material == null:
		return
	var tall := _max_height() + 4.0
	var glow := float(fire_material.get_shader_parameter("glow_length")) + 4.0
	var ratio := float(fire_material.get_shader_parameter("column_ratio"))
	for side in Side.values():
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var area: Rect2
		match side:
			Side.TOP:
				area = Rect2(-half.x - 4.0, -half.y - tall, size.x + 8.0, tall + glow)
			Side.BOTTOM:
				area = Rect2(-half.x - 4.0, half.y - tall, size.x + 8.0, tall + glow)
			_:
				var x := -half.x if side == Side.LEFT else half.x
				var width := tall * ratio + glow
				area = Rect2(x - width, -half.y - tall, width * 2.0, size.y + tall + 4.0)
		rect.position = area.position
		rect.size = area.size
		var mat := fire_material.duplicate() as ShaderMaterial
		mat.set_shader_parameter("side_mode", 0 if side == Side.TOP or side == Side.BOTTOM else 1)
		rect.material = mat
		add_child(rect)
		_rects.append(rect)
		_materials.append(mat)
	_update_shader(Vector2.INF)


func _max_height() -> float:
	if fire_material == null:
		return 60.0
	var idle := float(fire_material.get_shader_parameter("idle_height"))
	var rise := float(fire_material.get_shader_parameter("rise_height"))
	# Língua mais alta (1,3x) e a labareda de quando acende.
	return (idle + rise) * 1.3 * (1.0 + ignite_burst * 0.5)


func _apply_active() -> void:
	if not is_node_ready():
		return
	if _body:
		for shape in _body.get_children():
			(shape as CollisionShape2D).set_deferred("disabled", not active)
	if active and not Engine.is_editor_hint():
		_burst = 1.0
		_spark_burst_all(40)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_power = 1.0 if active else 0.35
		_update_shader(Vector2.INF)
		return
	_power = move_toward(_power, 1.0 if active else 0.0, fade_speed * delta)
	_burst = move_toward(_burst, 0.0, burst_decay * delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var local := to_local(player.global_position) if player else Vector2.INF
	_update_shader(local)
	_update_sparks(local, delta)
	var shown := _power > 0.01
	for rect in _rects:
		rect.visible = shown
	queue_redraw()


## Distância do ponto até a borda `side` e o ponto mais próximo nela (local).
func _closest(side: int, point: Vector2) -> Array:
	var half := size / 2.0
	var a: Vector2
	var b: Vector2
	match side:
		Side.TOP:
			a = Vector2(-half.x, -half.y); b = Vector2(half.x, -half.y)
		Side.BOTTOM:
			a = Vector2(-half.x, half.y); b = Vector2(half.x, half.y)
		Side.LEFT:
			a = Vector2(-half.x, -half.y); b = Vector2(-half.x, half.y)
		_:
			a = Vector2(half.x, -half.y); b = Vector2(half.x, half.y)
	var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
	return [point.distance_to(closest), closest]


func _proximity(distance: float) -> float:
	var t := clampf(1.0 - distance / reveal_distance, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _update_shader(player_local: Vector2) -> void:
	var half := size / 2.0
	var origin := global_position
	var power := _power * (1.0 + _burst * ignite_burst)
	for side in _materials.size():
		var mat := _materials[side]
		var near := 0.0
		var focus := 0.0
		if player_local != Vector2.INF and active:
			var hit := _closest(side, player_local)
			near = _proximity(hit[0])
			var spot: Vector2 = hit[1] + origin
			focus = spot.x if side == Side.TOP or side == Side.BOTTOM else spot.y
		match side:
			Side.TOP:
				mat.set_shader_parameter("base_line", origin.y - half.y)
				mat.set_shader_parameter("span", Vector2(origin.x - half.x, origin.x + half.x))
			Side.BOTTOM:
				mat.set_shader_parameter("base_line", origin.y + half.y)
				mat.set_shader_parameter("span", Vector2(origin.x - half.x, origin.x + half.x))
			Side.LEFT:
				mat.set_shader_parameter("base_line", origin.x - half.x)
				mat.set_shader_parameter("span", Vector2(origin.y - half.y, origin.y + half.y))
			Side.RIGHT:
				mat.set_shader_parameter("base_line", origin.x + half.x)
				mat.set_shader_parameter("span", Vector2(origin.y - half.y, origin.y + half.y))
		mat.set_shader_parameter("power", power)
		mat.set_shader_parameter("proximity", near)
		mat.set_shader_parameter("focus", focus)


# --- Faíscas (procedurais) ---

func _update_sparks(player_local: Vector2, delta: float) -> void:
	for spark in _sparks:
		var vel: Vector2 = spark["vel"]
		vel += Vector2(_rng.randf_range(-60.0, 60.0), -40.0) * delta
		spark["vel"] = vel
		spark["pos"] = (spark["pos"] as Vector2) + vel * delta
		spark["life"] = float(spark["life"]) - delta
	_sparks.assign(_sparks.filter(func(spark: Dictionary) -> bool: return spark["life"] > 0.0))
	if not active or _power < 0.2:
		return

	# Perto do player: chuva de faíscas no trecho da borda mais próximo.
	var rate := idle_spark_rate
	var best := [INF, Vector2.ZERO]
	if player_local != Vector2.INF:
		for side in Side.values():
			var hit := _closest(side, player_local)
			if hit[0] < best[0]:
				best = hit
	var near := _proximity(best[0]) if best[0] < INF else 0.0
	rate += spark_rate * near
	_spark_debt += rate * delta
	while _spark_debt >= 1.0:
		_spark_debt -= 1.0
		if _rng.randf() < near:
			_spawn_spark(best[1] + Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-4.0, 4.0)), 1.0 + near)
		else:
			_spawn_spark(_random_edge_point(), 0.7)


func _random_edge_point() -> Vector2:
	var half := size / 2.0
	var perimeter := (size.x + size.y) * 2.0
	var d := _rng.randf() * perimeter
	if d < size.x:
		return Vector2(-half.x + d, -half.y)
	d -= size.x
	if d < size.x:
		return Vector2(-half.x + d, half.y)
	d -= size.x
	if d < size.y:
		return Vector2(-half.x, -half.y + d)
	d -= size.y
	return Vector2(half.x, -half.y + d)


func _spawn_spark(at: Vector2, strength: float) -> void:
	if _sparks.size() > 220:
		return
	var life := spark_life * _rng.randf_range(0.5, 1.0)
	_sparks.append({
		"pos": at,
		"vel": Vector2(_rng.randf_range(-15.0, 15.0), -spark_speed * _rng.randf_range(0.5, 1.2) * strength),
		"life": life,
		"max": life,
		"color": spark_colors[_rng.randi() % spark_colors.size()] if not spark_colors.is_empty() else Color.ORANGE,
	})


func _spark_burst_all(count: int) -> void:
	for i in count:
		_spawn_spark(_random_edge_point(), 1.6)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size / 2.0, size), Color(1.0, 0.45, 0.1), false, 1.0)
		return
	for spark in _sparks:
		var t: float = spark["life"] / spark["max"]
		var color: Color = spark["color"]
		color.a = t
		var px := 2.0 if t > 0.5 else 1.0
		draw_rect(Rect2((spark["pos"] as Vector2).round(), Vector2(px, px)), color)
