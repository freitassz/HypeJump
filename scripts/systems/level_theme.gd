class_name LevelTheme
extends Node
## Paleta de uma fase (padrão: "Amanhecer"). Pinta cenário, personagens, efeitos e HUD,
## inclusive o que nasce durante o jogo. Precisa ser o PRIMEIRO filho da fase, para
## pintar antes de os outros nós guardarem as próprias cores.
## Regra: a cor de perigo só aparece no que machuca (ou avisa que vai machucar).

@export_group("Cenário")
@export var sky: Color = Color("f6c9c4")
@export var floor_color: Color = Color("fff4ea")
@export var wall: Color = Color("b58fb6")
## O que se vê dentro dos buracos: o céu lá embaixo.
@export var depth: Color = Color("75558f")
@export var pillar: Color = Color("d9a07c")

@export_group("Ilhas e céu")
@export var cloud: Color = Color("fde8dd")
@export var far_cloud: Color = Color("f9d6d0")
## Laterais das ilhas e a parte de baixo delas.
@export var cliff: Color = Color("c58ba4")
@export var underside: Color = Color("a8698f")
@export var depth_cloud: Color = Color("a585bd")
@export var depth_far_cloud: Color = Color("8a69a3")
## Face da frente das paredes e as marcas no chão.
@export var wall_face: Color = Color("8f6a9c")
@export var floor_mark: Color = Color("e6cdbd")

@export_group("Sinais")
@export var danger: Color = Color("e0245e")
## Cor do que é do jogador: rastro, cortes, o que ele devolve.
@export var accent: Color = Color("1fbfae")
@export var reward: Color = Color("f2a02b")
@export var gate: Color = Color("8a5fa8")
@export var ink: Color = Color("2a2048")

@export_group("Personagem")
@export var player_body: Color = Color("3b2f6b")
@export var player_wall: Color = Color("f2a02b")
@export var player_spent: Color = Color("8d86a8")

@export_group("Inimigos")
@export var runner: Color = Color("b85c3c")
@export var shooter: Color = Color("6a4fb8")
@export var shield: Color = Color("2f7d62")
@export var flyer: Color = Color("d9882a")
@export var ram_phases: Array[Color] = [Color("8b6a55"), Color("a8552f"), Color("7a2f45")]

var _level: Node


func _ready() -> void:
	_level = get_parent()
	RenderingServer.set_default_clear_color(sky)
	# Os irmãos já existem, mas ainda não rodaram o próprio `_ready`.
	for node in _level.find_children("*", "", true, false):
		_paint(node)
	get_tree().node_added.connect(_on_node_added)
	# A fase ainda está montando os filhos: o cenário entra depois.
	_build_scenery.call_deferred()


## Cria as camadas de cenário a partir do chão, das paredes e dos buracos da fase.
func _build_scenery() -> void:
	var floors: Array[Rect2] = []
	var walls: Array[Rect2] = []
	var holes: Array[Rect2] = []
	var last_floor := 0
	for child in _level.get_children():
		var script := child.get_script() as Script
		var file := script.resource_path.get_file() if script else ""
		if child is Polygon2D and child.name.begins_with("Floor"):
			floors.append(_bounds(child))
			last_floor = child.get_index()
		elif file == "wall.gd":
			walls.append(Rect2(child.position - child.size * 0.5, child.size))
		elif file == "hole.gd":
			holes.append(Rect2(child.position - child.size * 0.5, child.size))
	if floors.is_empty():
		return
	var backdrop := _layer(SkyScenery.Layer.BACKDROP, floors + walls, cloud)
	backdrop.far_color = far_cloud
	var detail := _layer(SkyScenery.Layer.FLOOR_DETAIL, floors, floor_mark)
	var depths := _layer(SkyScenery.Layer.DEPTHS, holes, depth_cloud)
	depths.far_color = depth_far_cloud
	# Ordem de desenho: fundo, chão, marcas, buracos e paredes, profundezas, player.
	_level.add_child(detail)
	_level.move_child(detail, last_floor + 1)
	_level.add_child(depths)
	var player := get_tree().get_first_node_in_group("player")
	if player and player.get_parent() == _level:
		_level.move_child(depths, player.get_index())
	_level.add_child(backdrop)
	_level.move_child(backdrop, 0)


func _layer(kind: SkyScenery.Layer, rects: Array[Rect2], tint: Color) -> SkyScenery:
	var node := SkyScenery.new()
	node.layer = kind
	node.rects = rects
	node.color = tint
	node.cliff_color = cliff
	node.under_color = underside
	return node


func _bounds(polygon: Polygon2D) -> Rect2:
	var rect := Rect2(polygon.polygon[0], Vector2.ZERO)
	for point in polygon.polygon:
		rect = rect.expand(point)
	rect.position += polygon.position
	return rect


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


## Coisas criadas durante o jogo montam os próprios desenhos no `_ready`: pinta depois.
func _on_node_added(node: Node) -> void:
	if node is CPUParticles2D or not _level.is_ancestor_of(node):
		return
	_paint_if_alive.call_deferred(node)


func _paint_if_alive(node: Variant) -> void:
	if is_instance_valid(node):
		_paint(node)


func _paint(node: Node) -> void:
	if node is Polygon2D and node.get_parent() == _level and node.name.begins_with("Floor"):
		node.color = floor_color
	elif node is Player:
		_paint_player(node)
	elif node is Enemy:
		_paint_enemy(node)
	elif node is Gate:
		node.closed_color = gate
		node.open_color = Color(gate, 0.22)
		node.queue_redraw()
	elif node is Spikes:
		node.base_color = floor_color.lerp(danger, 0.22)
		node.spike_color = danger
	elif node is Checkpoint:
		node.off_color = wall
		node.on_color = accent
		node.queue_redraw()
	elif node is Goal:
		node.color = reward
	elif node is BreakPillar:
		node.color = pillar
		node.crack_color = ink
		node.rubble_color = Color(pillar, 0.35)
		node.queue_redraw()
	elif node is ArenaZone:
		node.spawn_color = gate
	elif node is EnemyShot:
		_paint_first_shape(node, danger)
	elif node is BossRock:
		node.color = danger
		node.deflected_color = accent
		if not node.deflected:
			_paint_first_shape(node, danger)
	elif node is StampedeLamb:
		_paint_first_shape(node, danger)
	elif node is Shockwave:
		node.color = danger
	else:
		_paint_by_script(node)


## Peças sem classe própria e a interface.
func _paint_by_script(node: Node) -> void:
	var script := node.get_script() as Script
	if script == null:
		return
	match script.resource_path.get_file():
		"wall.gd":
			node.color = wall
			node.face_color = wall_face
		"hole.gd":
			node.color = depth
		"health_bar.gd":
			node.full_color = player_body
			node.empty_color = Color(ink, 0.2)
			node.outline_color = ink
		"hype_bar.gd":
			node.fill_color = accent
			node.level_color = accent.darkened(0.2)
			node.full_color = reward
			node.empty_color = Color(ink, 0.2)
			node.outline_color = ink
		"boss_bar.gd":
			node.fill_color = gate
			node.enraged_color = reward
			node.empty_color = Color(ink, 0.55)
			node.outline_color = ink
			node.text_color = ink
		"score_label.gd", "debug_hud.gd":
			node.add_theme_color_override("font_outline_color", ink)
			node.add_theme_constant_override("outline_size", 3)


func _paint_player(player: Player) -> void:
	(player.get_node("Visual/Body") as Polygon2D).color = player_body
	player.wall_color = player_wall
	player.dash_color = accent
	player.spent_color = player_spent
	player.trail_color = accent
	var combat := player.get_node_or_null("Combat") as Combat
	if combat:
		combat.slash_color = Color(accent, 0.8)
		combat.finisher_color = Color(reward, 0.9)
		combat.launch_color = Color("3b82e0", 0.85)
		combat.kunai_color = ink
		combat.wave_color = Color(accent, 0.95)
		combat.super_reticle_color = Color(reward, 0.95)
	var effects := player.get_node_or_null("Effects")
	if effects:
		effects.color_combo = accent
		effects.color_finisher = reward
		effects.color_launch = Color("3b82e0")
		effects.color_dash = player_body
		effects.color_kunai = ink
		effects.color_wave = accent
		effects.color_super = reward
		effects.dash_color = Color(accent, 0.9)
		effects.land_color = Color(wall, 0.9)
		effects.shot_color = danger


func _paint_enemy(enemy: Enemy) -> void:
	var body := enemy.get_node("Visual/Body") as Polygon2D
	enemy.flash_color = ink
	enemy.warn_color = danger
	match enemy.scene_file_path.get_file():
		"runner.tscn":
			body.color = runner
		"shooter.tscn":
			body.color = shooter
			enemy.set("spread_warn_color", reward)
		"shield.tscn":
			body.color = shield
			(enemy.get_node("Visual/Shield") as Polygon2D).color = ink
			enemy.set("block_color", ink)
		"flyer.tscn":
			body.color = flyer
			enemy.set("mark_color", Color(danger, 0.9))
		"ram.tscn":
			body.color = ram_phases[0]
			enemy.set("phase_colors", ram_phases)
			enemy.set("telegraph_color", Color(danger, 0.9))
			enemy.set("curve_color", Color(gate, 0.8))
			enemy.set("dust_color", wall)
			enemy.set("guard_color", ink)


func _paint_first_shape(node: Node, color: Color) -> void:
	for child in node.get_children():
		if child is Polygon2D:
			child.color = color
			return
