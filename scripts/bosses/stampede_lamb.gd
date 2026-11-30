class_name StampedeLamb
extends Node2D
## Carneirinho da debandada: pisca parado na borda e atravessa a arena em linha reta.

var velocity: Vector2 = Vector2.RIGHT * 110.0
## Tempo de aviso antes de começar a correr.
var delay: float = 0.8
## Distância a percorrer antes de sumir.
var distance: float = 360.0
var color: Color = Color(0.9, 0.86, 0.8)

var _traveled: float = 0.0


func _ready() -> void:
	add_to_group("boss_hazards")
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-5, -5), Vector2(3, -5), Vector2(6, 0),
			Vector2(3, 5), Vector2(-5, 5), Vector2(-7, 0)])
	body.color = color
	add_child(body)
	var horn := Polygon2D.new()
	horn.polygon = PackedVector2Array([Vector2(3, -4), Vector2(9, -6), Vector2(7, 0),
			Vector2(9, 6), Vector2(3, 4), Vector2(5, 0)])
	horn.color = Color(0.35, 0.22, 0.18)
	add_child(horn)
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		modulate.a = 0.35 if fmod(delay, 0.2) > 0.1 else 0.8
		return
	modulate.a = 1.0
	var motion := velocity * delta
	global_position += motion
	_traveled += motion.length()
	if _traveled >= distance:
		queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.global_position.distance_to(global_position) <= 10.0:
		player.take_hit(global_position - velocity.normalized() * 8.0)
