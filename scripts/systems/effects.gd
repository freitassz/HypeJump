class_name Effects
extends RefCounted
## Explosões de partículas de uma vez só, sem textura (cada partícula é um quadradinho).
## Ficam no mundo, não presas a quem as criou, e se apagam ao terminar.


## Uma rajada de partículas.
## `direction` vazio (ZERO) espalha em todas as direções.
static func burst(parent: Node, at: Vector2, color: Color, amount: int, speed: float,
		direction: Vector2 = Vector2.ZERO, spread_degrees: float = 180.0,
		lifetime: float = 0.3, size: float = 1.5) -> CPUParticles2D:
	if parent == null or amount <= 0:
		return null
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = lifetime
	particles.gravity = Vector2.ZERO
	particles.direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	particles.spread = 180.0 if direction == Vector2.ZERO else spread_degrees
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	# Freia até quase parar no fim da vida.
	particles.damping_min = speed * 1.5
	particles.damping_max = speed * 2.5
	particles.scale_amount_min = size * 0.6
	particles.scale_amount_max = size
	particles.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	particles.color_ramp = fade
	particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	return particles
