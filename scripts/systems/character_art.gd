class_name CharacterArt
extends Node2D
## Desenho de um personagem só com formas, por cima do `Body` (a silhueta).
## Olha para onde vai, mexe pés e asas e segue a cor do corpo (inclusive ao piscar).

enum Kind { HERO, BOAR, MAGE, KNIGHT, BIRD, RAM }

@export var kind: Kind = Kind.HERO

@export_group("Cores")
@export var skin: Color = Color("ffd9c0")
@export var eyes: Color = Color("1a1430")
## Chifres, presas, bico e detalhes claros.
@export var bone: Color = Color("fff1d0")
@export var dark: Color = Color("3a2a35")
## Mangueira do bombeiro (era o lenço); fica `scarf_full` com o Hype cheio.
@export var scarf: Color = Color("4fd6ff")
@export var scarf_full: Color = Color("ffffff")
## Olhos acesos e brilhos dos inimigos.
@export var glow: Color = Color("ffd23a")
## Capacete e faixas refletivas do bombeiro.
@export var helmet: Color = Color("ffd23a")

@export_group("Lenço")
@export var scarf_points: int = 7
@export var scarf_segment: float = 2.4
## Quanto o lenço é jogado para trás conforme a velocidade.
@export var scarf_wind: float = 0.012

var _facing: Vector2 = Vector2.DOWN
var _walk: float = 0.0
var _time: float = 0.0
var _moving: bool = false
var _scarf: PackedVector2Array = PackedVector2Array()
## Camada atrás do corpo (pés, asas, lenço).
var _back: Node2D

@onready var _body: Polygon2D = get_parent() as Polygon2D
@onready var _actor: CharacterBody2D = _find_actor()


func _ready() -> void:
	_back = Node2D.new()
	_back.show_behind_parent = true
	_back.draw.connect(_draw_back)
	add_child(_back)
	# Filho do `Body`: assim fica atrás da silhueta, não só atrás deste nó.
	_back.reparent.call_deferred(_body)
	_time = randf() * 10.0


func _find_actor() -> CharacterBody2D:
	var node := get_parent()
	while node and not node is CharacterBody2D:
		node = node.get_parent()
	return node as CharacterBody2D


func _process(delta: float) -> void:
	if _actor == null or _body == null:
		return
	_time += delta
	var speed := _actor.velocity.length()
	_moving = speed > 12.0
	if _moving:
		_walk += delta * clampf(speed * 0.12, 6.0, 22.0)
	_facing = _facing.slerp(_wanted_facing(), 1.0 - exp(-18.0 * delta)).normalized()
	queue_redraw()
	if is_instance_valid(_back):
		if _back.get_parent() == _body:
			_body.move_child(_back, 0)
		_back.queue_redraw()


## O lenço segue a física: os pontos e o corpo são lidos no mesmo instante, e a
## interpolação da física move o desenho inteiro junto, sem tremer.
func _physics_process(delta: float) -> void:
	if kind == Kind.HERO and _actor and _body:
		_update_scarf(delta)


## Para onde o personagem olha.
func _wanted_facing() -> Vector2:
	var direction := Vector2.ZERO
	if _actor is Player:
		direction = (_actor as Player).facing
	elif "mode" in _actor and _actor.get("_charge_direction") != null and (_actor as Enemy).is_dangerous():
		direction = _actor.get("_charge_direction")
	elif kind == Kind.KNIGHT:
		direction = _actor.get("facing")
	else:
		var player := get_tree().get_first_node_in_group("player") as Player
		if _moving and kind != Kind.MAGE:
			direction = _actor.velocity
		elif player:
			direction = player.global_position - _actor.global_position
	return direction.normalized() if direction.length_squared() > 0.001 else _facing


func _draw() -> void:
	if _body == null:
		return
	match kind:
		Kind.HERO:
			_draw_hero()
		Kind.BOAR:
			_draw_boar()
		Kind.MAGE:
			_draw_mage()
		Kind.KNIGHT:
			_draw_knight()
		Kind.BIRD:
			_draw_bird()
		Kind.RAM:
			_draw_ram()


func _draw_back() -> void:
	if _body == null:
		return
	match kind:
		Kind.HERO:
			_draw_feet(3.0, 6.0, Vector2(3, 3))
			_draw_scarf()
		Kind.BOAR:
			_draw_feet(4.5, 5.5, Vector2(3, 3))
		Kind.KNIGHT:
			_draw_feet(3.5, 6.0, Vector2(4, 3))
		Kind.RAM:
			_draw_feet(7.0, 11.0, Vector2(5, 5))
		Kind.BIRD:
			_draw_wings()


# --- Partes comuns ---

func _draw_feet(apart: float, low: float, size: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var lift := maxf(sin(_walk + (0.0 if side < 0.0 else PI)), 0.0) * 2.0 if _moving else 0.0
		var at := Vector2(side * apart, low - lift) - size * 0.5
		_back.draw_rect(Rect2(at, size), dark)


## Dois olhos que acompanham o olhar; de costas, somem.
func _draw_eyes(center: Vector2, apart: float, size: float, color: Color) -> void:
	if _facing.y < -0.55:
		return
	var look := center + Vector2(_facing.x * 2.0, maxf(_facing.y, 0.0))
	var spread := apart * (1.0 - absf(_facing.x) * 0.45)
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(look + Vector2(side * spread - size * 0.5, -size * 0.5), Vector2(size, size * 1.4)), color)


func _ellipse(center: Vector2, radius: Vector2, points: int = 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points:
		var angle := TAU * i / points
		out.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return out


# --- Herói: bombeiro de capacete, faixa refletiva e mangueira ---

func _draw_hero() -> void:
	var base := _body.color
	var back := _facing.y < -0.55
	if back:
		# De costas: o cilindro de ar.
		draw_rect(Rect2(-3, -3, 6, 8), Color("c8c8d0"))
		draw_rect(Rect2(-3, -3, 6, 1.5), Color("8a8a96"))
	# Faixas refletivas no casaco.
	draw_rect(Rect2(-6, 2.5, 12, 1.6), helmet)
	draw_rect(Rect2(-6, 5.0, 12, 1.0), helmet.darkened(0.25))
	if not back:
		var face := Vector2(_facing.x * 1.5, -0.8)
		draw_colored_polygon(_ellipse(face, Vector2(3.8, 2.6)), skin)
		_draw_eyes(Vector2(0, -1.0), 1.6, 1.1, eyes)
	# Capacete: aba larga, cúpula e o brasão na frente.
	var tip := Vector2(_facing.x * 1.2, maxf(_facing.y, 0.0) * 0.8)
	draw_colored_polygon(_ellipse(Vector2(0, -3.8) - tip * 0.5, Vector2(7.5, 2.0), 12), helmet.darkened(0.2))
	draw_colored_polygon(_ellipse(Vector2(0, -5.5), Vector2(5.0, 3.4), 12), helmet)
	draw_line(Vector2(-3, -7.5), Vector2(0, -8.6), helmet.lightened(0.4), 1.0)
	if not back:
		draw_rect(Rect2(tip.x * 1.5 - 1.2, -6.8, 2.4, 2.4), base)


func _update_scarf(delta: float) -> void:
	var anchor := global_transform * Vector2(-_facing.x * 3.0, 1.5)
	if _scarf.size() != scarf_points or _scarf[0].distance_to(anchor) > 40.0:
		_scarf.resize(scarf_points)
		_scarf.fill(anchor)
	_scarf[0] = anchor
	var wind := -_actor.velocity * scarf_wind - _facing * 0.25 + Vector2(0, 0.35)
	for i in range(1, scarf_points):
		var wave := Vector2(0, sin(_time * 14.0 - i * 1.1) * clampf(_actor.velocity.length() / 220.0, 0.15, 0.7))
		var point := _scarf[i] + (wind + wave) * delta * 60.0
		var offset := point - _scarf[i - 1]
		_scarf[i] = _scarf[i - 1] + offset.limit_length(scarf_segment)


func _draw_scarf() -> void:
	if _scarf.size() < 2:
		return
	var hype := _actor.get_node_or_null("Hype") as Hype
	var color := scarf_full if hype and hype.is_full() else scarf
	var inverse := global_transform.affine_inverse()
	for i in range(1, _scarf.size()):
		var width := lerpf(4.0, 1.0, float(i) / _scarf.size())
		_back.draw_line(inverse * _scarf[i - 1], inverse * _scarf[i], color, width)


# --- Corredor: cão do inferno com presas e crista ---

func _draw_boar() -> void:
	var base := _body.color
	# Crista nas costas.
	for x: float in [-4.0, 0.0, 4.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, -5), Vector2(x - _facing.x * 2.0, -9),
				Vector2(x + 2, -5)]), base.darkened(0.35))
	var head := _facing * 4.0 + Vector2(0, 0.5)
	for side: float in [-1.0, 1.0]:
		var ear := head + Vector2(side * 3.5, -3.5)
		draw_colored_polygon(PackedVector2Array([ear + Vector2(-1.5, 1), ear + Vector2(side, -3),
				ear + Vector2(1.5, 1)]), base.darkened(0.2))
	draw_colored_polygon(_ellipse(head, Vector2(5.0, 4.2)), base.lightened(0.12))
	_draw_eyes(head + Vector2(0, -1.5), 2.2, 1.3, glow)
	var snout := head + _facing * 2.5 + Vector2(0, 1.5)
	draw_colored_polygon(_ellipse(snout, Vector2(2.4, 1.8), 8), base.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		var root := snout + _facing.orthogonal() * side * 2.2
		draw_line(root, root + _facing * 2.0 + Vector2(0, -2.2), bone, 1.2)


# --- Atirador: capetinha de chifres e tridente ---

func _draw_mage() -> void:
	var base := _body.color
	draw_colored_polygon(_ellipse(Vector2(_facing.x, -2.5), Vector2(4.0, 3.2)), base.lightened(0.15))
	_draw_eyes(Vector2(0, -2.5), 1.6, 1.1, glow if _facing.y > -0.55 else eyes)
	for side: float in [-1.0, 1.0]:
		var root := Vector2(side * 3.0, -5.0)
		draw_colored_polygon(PackedVector2Array([root + Vector2(-1.2, 0), root + Vector2(side * 2.0, -4.5),
				root + Vector2(1.2, 0)]), bone)
	var hand := Vector2(6.0 if _facing.x >= 0.0 else -6.0, 2.0)
	draw_line(hand + Vector2(0, 5), hand + Vector2(0, -6), dark, 1.2)
	var charging: bool = float(_actor.get("_shot_left")) <= float(_actor.get("windup_time"))
	var prong := glow if charging else bone
	for x: float in [-2.0, 0.0, 2.0]:
		draw_line(hand + Vector2(x, -6), hand + Vector2(x, -9.5 if x == 0.0 else -8.5), prong, 1.0)
	draw_line(hand + Vector2(-2, -6), hand + Vector2(2, -6), prong, 1.0)
	if charging:
		draw_circle(hand + Vector2(0, -8), 2.2, glow)


# --- Escudo: cavaleiro de elmo ---

func _draw_knight() -> void:
	var base := _body.color
	draw_colored_polygon(_ellipse(Vector2(0, -3.5), Vector2(5.0, 4.2)), base.lightened(0.28))
	if _facing.y > -0.55:
		draw_rect(Rect2(-3.5 + _facing.x * 2.0, -4.2, 7, 1.8), eyes)
	draw_colored_polygon(PackedVector2Array([Vector2(-1.2, -7), Vector2(-_facing.x * 4.0, -11.5),
			Vector2(1.2, -7)]), glow)
	draw_rect(Rect2(-6, 1.5, 12, 1.5), dark)
	draw_rect(Rect2(-1, 1.5, 2, 1.5), bone)


# --- Voador: morcego que bate asas ---

func _draw_wings() -> void:
	var base := _body.color
	var flying: bool = (_actor as Enemy).is_flying()
	var flap := sin(_time * 16.0) * 4.0 if flying else 3.0
	for side: float in [-1.0, 1.0]:
		_back.draw_colored_polygon(PackedVector2Array([Vector2(side * 3, -2), Vector2(side * 12, -4 + flap),
				Vector2(side * 9, 1 + flap * 0.5), Vector2(side * 4, 3)]), base.darkened(0.25))


func _draw_bird() -> void:
	var base := _body.color
	draw_colored_polygon(_ellipse(Vector2(0, 2), Vector2(3.0, 2.8), 8), bone)
	draw_line(Vector2(0, -5.5), Vector2(-_facing.x * 3.0, -9), base.darkened(0.3), 1.5)
	_draw_eyes(Vector2(0, -2.2), 2.0, 1.4, eyes)
	var beak := _facing * 4.0 + Vector2(0, -0.5)
	var side := _facing.orthogonal() * 1.8
	draw_colored_polygon(PackedVector2Array([beak + side, beak + _facing * 4.0, beak - side]), glow.darkened(0.15))


# --- Bode (e os outros chefes por enquanto): pelo em tufos e cara escura ---

func _draw_ram() -> void:
	var base := _body.color
	for spot: Vector2 in [Vector2(-6, -6), Vector2(2, -8), Vector2(7, -3), Vector2(-8, 2), Vector2(5, 6), Vector2(-2, 7), Vector2(-1, -1)]:
		draw_circle(spot - _facing * 1.5, 4.2, base.lightened(0.16))
	var head := _facing * 8.0
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(_ellipse(head + Vector2(side * 7.0, -1.0), Vector2(2.6, 1.6), 8), dark.lightened(0.15))
	draw_colored_polygon(_ellipse(head, Vector2(6.0, 5.5), 12), dark)
	draw_circle(head + Vector2(0, -4.5), 2.8, base.lightened(0.25))
	_draw_eyes(head + Vector2(0, -0.8), 2.6, 1.8, glow if (_actor as Enemy).is_dangerous() else bone)
	draw_rect(Rect2(head + _facing * 2.0 + Vector2(-1.5, 2.0), Vector2(3, 1)), bone.darkened(0.3))
