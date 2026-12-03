class_name SkyScenery
extends Node2D
## Cenário do inferno, só com formas. São três camadas, criadas pelo `LevelTheme`:
## BACKDROP (atrás de tudo): fumaça subindo, brasas e as laterais das plataformas de rocha.
## FLOOR_DETAIL (sobre o chão): rachaduras que dão noção de velocidade.
## DEPTHS (sobre os buracos): lava lá embaixo e a beirada do abismo.

enum Layer { BACKDROP, FLOOR_DETAIL, DEPTHS }

var layer: Layer = Layer.BACKDROP
## Retângulos em coordenadas da fase: chão e paredes, só chão, ou buracos.
var rects: Array[Rect2] = []

## Cor principal da camada (nuvem perto, marca do chão ou nuvem do abismo).
var color: Color = Color.WHITE
## Segunda cor (nuvem longe).
var far_color: Color = Color(1, 1, 1, 0.5)
## Lateral das ilhas e parte de baixo delas.
var cliff_color: Color = Color.GRAY
var under_color: Color = Color.DIM_GRAY

var cliff_height: float = 12.0
## Luz de lava vinda de baixo nas laterais e na parte de baixo das plataformas (transparente desliga).
var rim_color: Color = Color(0, 0, 0, 0)
## Quanto a fumaça sobe sozinha (px por segundo).
var drift: float = 8.0
## Brasas subindo no fundo (cor transparente desliga).
var ember_color: Color = Color(0, 0, 0, 0)

var _time: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	# O chão não se move; as outras camadas dependem da câmera.
	if layer != Layer.FLOOR_DETAIL:
		_time += delta
		queue_redraw()


func _draw() -> void:
	match layer:
		Layer.BACKDROP:
			_draw_backdrop()
		Layer.FLOOR_DETAIL:
			_draw_floor_detail()
		Layer.DEPTHS:
			_draw_depths()


## Área visível, em coordenadas desta camada, com folga.
func _view() -> Rect2:
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else Vector2(160, 90)
	var size := get_viewport_rect().size + Vector2(80, 80)
	return Rect2(to_local(center) - size * 0.5, size)


func _draw_backdrop() -> void:
	var view := _view()
	# Quanto menor a profundidade, mais longe: acompanha a câmera quase por inteiro.
	_each_cloud(view, 0.25, Vector2(150, 90), 11, func(puffs: Array) -> void:
		for puff: PackedVector2Array in puffs:
			draw_colored_polygon(puff, far_color))
	_each_cloud(view, 0.55, Vector2(230, 140), 23, func(puffs: Array) -> void:
		for puff: PackedVector2Array in puffs:
			draw_colored_polygon(puff, color))
	_draw_embers(view)
	# Plataformas: o mesmo contorno, deslocado para baixo; chão e paredes cobrem o resto.
	for rect in rects:
		var under := Rect2(rect.position + Vector2(10, cliff_height + 8), rect.size - Vector2(20, 0))
		if under.size.x > 0.0 and under.intersects(view):
			draw_rect(under, under_color)
	for rect in rects:
		var side := Rect2(rect.position + Vector2(0, cliff_height), rect.size)
		if side.intersects(view):
			draw_rect(side, cliff_color)
	if rim_color.a > 0.0:
		_draw_lava_light(view)


## A lava ilumina de baixo: a parte de baixo das plataformas e o pé da lateral esquentam,
## com uma tremida lenta. Bandas em degraus, sem gradiente liso, para combinar com o pixel.
func _draw_lava_light(view: Rect2) -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 3.1) + 0.06 * sin(_time * 7.3)
	for rect in rects:
		var under := Rect2(rect.position + Vector2(10, cliff_height + 8), rect.size - Vector2(20, 0))
		var side := Rect2(rect.position + Vector2(0, cliff_height), rect.size)
		if not side.intersects(view):
			continue
		# Pé da lateral: três degraus mais quentes quanto mais baixo.
		for step in 3:
			var band := Rect2(side.position.x, rect.end.y + cliff_height - 3.0 * (step + 1), side.size.x, 3.0)
			draw_rect(band, Color(rim_color, 0.09 * (3 - step) * flicker))
		# Parte de baixo da plataforma e a linha de brasa na quina.
		if under.size.x > 0.0:
			draw_rect(under, Color(rim_color, 0.32 * flicker))
			draw_rect(Rect2(under.position + Vector2(0, 6), Vector2(under.size.x, 2)), Color(rim_color, 0.75 * flicker))


## Tracinhos espalhados: sem eles, num chão liso não se sente a velocidade.
func _draw_floor_detail() -> void:
	var cell := 28.0
	for rect in rects:
		for x in range(floori(rect.position.x / cell), ceili(rect.end.x / cell)):
			for y in range(floori(rect.position.y / cell), ceili(rect.end.y / cell)):
				var seed_value := hash(Vector2i(x, y))
				if seed_value % 5 > 1:
					continue
				var point := Vector2(x, y) * cell + Vector2(
						4 + (seed_value >> 3) % 20, 4 + (seed_value >> 9) % 20)
				if not rect.grow(-5.0).has_point(point):
					continue
				if seed_value % 5 == 0:
					# Rachadura em zigue-zague.
					draw_polyline(PackedVector2Array([point, point + Vector2(3, -2), point + Vector2(5, 1),
							point + Vector2(8, -1)]), color, 1.0)
				else:
					draw_rect(Rect2(point, Vector2(3, 1)), color)


func _draw_depths() -> void:
	var view := _view()
	for rect in rects:
		if not rect.intersects(view):
			continue
		var window := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
				rect.end, Vector2(rect.position.x, rect.end.y)])
		var area := rect.intersection(view)
		_each_cloud(area, 0.4, Vector2(90, 70), 37, func(puffs: Array) -> void:
			_draw_clipped(puffs, window, far_color))
		_each_cloud(area, 0.7, Vector2(130, 100), 41, func(puffs: Array) -> void:
			_draw_clipped(puffs, window, color))
		# Parede do abismo na borda de cima e uma luz fina nas laterais.
		var face := minf(cliff_height * 0.7, rect.size.y)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, face)), cliff_color)
		draw_rect(Rect2(rect.position + Vector2(0, face), Vector2(rect.size.x, 3)), under_color)
		draw_line(rect.position, Vector2(rect.position.x, rect.end.y), cliff_color, 2.0)
		draw_line(Vector2(rect.end.x, rect.position.y), rect.end, cliff_color, 2.0)


## Brasas que sobem devagar, com paralaxe; sempre as mesmas por célula.
func _draw_embers(view: Rect2) -> void:
	if ember_color.a <= 0.0:
		return
	var cell := 40.0
	var rise := fmod(_time * 18.0, cell)
	for x in range(floori(view.position.x / cell), ceili(view.end.x / cell)):
		for y in range(floori(view.position.y / cell) - 1, ceili(view.end.y / cell) + 1):
			var seed_value := hash(Vector2i(x, y))
			if seed_value % 3 != 0:
				continue
			var sway := sin(_time * 2.0 + seed_value % 7) * 3.0
			var point := Vector2(x * cell + seed_value % 37 + sway, y * cell + (seed_value >> 5) % 37 - rise)
			var flicker := 0.5 + 0.5 * sin(_time * 6.0 + seed_value % 11)
			draw_rect(Rect2(point, Vector2(1.5, 1.5)), Color(ember_color, ember_color.a * flicker))


func _draw_clipped(puffs: Array, window: PackedVector2Array, tint: Color) -> void:
	for puff: PackedVector2Array in puffs:
		for piece in Geometry2D.intersect_polygons(puff, window):
			# Sobras degeneradas do recorte não triangulam.
			if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, tint)


## Chama `paint` para cada nuvem que aparece em `area`. As nuvens são sorteadas por
## célula (sempre iguais) e se deslocam com paralaxe: `depth` 1 é o plano do chão.
func _each_cloud(area: Rect2, depth: float, cell: Vector2, salt: int, paint: Callable) -> void:
	var camera := get_viewport().get_camera_2d()
	var center := to_local(camera.get_screen_center_position()) if camera else Vector2.ZERO
	var shift := center * (1.0 - depth) + Vector2(0.0, -_time * drift * depth)
	var local := Rect2(area.position - shift, area.size).grow(50.0)
	for x in range(floori(local.position.x / cell.x), ceili(local.end.x / cell.x)):
		for y in range(floori(local.position.y / cell.y), ceili(local.end.y / cell.y)):
			var seed_value := hash(Vector3i(x, y, salt))
			if seed_value % 4 == 0:
				continue
			var base := Vector2(x, y) * cell + shift + Vector2(
					(seed_value >> 4) % int(cell.x * 0.6), (seed_value >> 12) % int(cell.y * 0.6))
			var width := 18.0 + (seed_value >> 7) % 16
			if not area.grow(width * 2.0).has_point(base):
				continue
			paint.call([
				_ellipse(base, Vector2(width, width * 0.3)),
				_ellipse(base + Vector2(-width * 0.25, -width * 0.2), Vector2(width * 0.45, width * 0.3)),
				_ellipse(base + Vector2(width * 0.3, -width * 0.12), Vector2(width * 0.35, width * 0.22)),
			])


func _ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 14:
		var angle := TAU * i / 14.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points
