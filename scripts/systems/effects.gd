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


## Deforma `node` esticando ao longo de `direction` e volta ao normal em `duration`.
## `amount` positivo estica na direção (e afina no outro eixo); negativo achata.
## Mexe só no `transform` do nó; outro squash no mesmo nó substitui o anterior.
static func squash(node: Node2D, direction: Vector2, amount: float, duration: float) -> void:
	if node == null or is_zero_approx(amount) or duration <= 0.0 or direction == Vector2.ZERO:
		return
	if not node.has_meta(&"squash_base"):
		node.set_meta(&"squash_base", node.transform)
	var base: Transform2D = node.get_meta(&"squash_base")
	if node.has_meta(&"squash_tween"):
		var old: Tween = node.get_meta(&"squash_tween")
		if old and old.is_valid():
			old.kill()
	var d := direction.normalized()
	var tween := node.create_tween()
	# Segura a deformação no começo e volta suave.
	tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(t: float) -> void:
		node.transform = stretch_transform(d, t) * base, amount, 0.0, duration)
	node.set_meta(&"squash_tween", tween)


## Escala `1 + amount` ao longo de `d` e o inverso no eixo perpendicular (mantém a área).
static func stretch_transform(d: Vector2, amount: float) -> Transform2D:
	var along := maxf(1.0 + amount, 0.1)
	var across := 1.0 / along
	var p := d.orthogonal()
	var x := d * (along * d.x) + p * (across * p.x)
	var y := d * (along * d.y) + p * (across * p.y)
	return Transform2D(x, y, Vector2.ZERO)
