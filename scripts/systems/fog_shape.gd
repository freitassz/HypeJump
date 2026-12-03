@tool
extends StaticBody2D
## Névoa negra em qualquer formato. Desenhe a ÁREA JOGÁVEL com o Path2D "Shape":
## o que está dentro da curva fica livre e o que está fora vira névoa
## (ligue `invert` para o contrário: névoa dentro, como uma ilha).
##
## O script rasteriza a curva num mapa de distância, entrega ao shader e cria a colisão.
## No editor, depois de mexer na curva, clique em "Atualizar névoa" no Inspector.

## Material base (ajuste cores e espessura nele). Cada instância usa uma cópia própria.
@export var fog_material: ShaderMaterial

## Quanto de névoa existe além da curva, em px. Fora disso o jogador não vê nada desenhado.
@export_range(32.0, 600.0, 1.0) var fog_margin: float = 200.0
## Pixels do jogo por célula do mapa de distância. Menor = mais preciso e mais lento de gerar.
@export_range(1, 8) var resolution: int = 3
## Arredonda os cantos da curva (0 = usa a curva como está).
@export_range(0, 4) var smooth_iterations: int = 2
## Névoa dentro da curva em vez de fora.
@export var invert: bool = false
## Liga/desliga a colisão.
@export var solid: bool = true
## Quanto a colisão avança para dentro da névoa, em px.
@export var collision_offset: float = 10.0
## Cada instância ganha uma borda diferente, de forma estável (depende da posição).
@export var seed_from_position: bool = true
@export var fog_seed: float = 0.0
@export_tool_button("Atualizar névoa", "Reload") var rebuild_button = rebuild

@onready var _path: Path2D = $Shape
@onready var _visual: ColorRect = $Visual
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	rebuild()


## Lê a curva, gera o mapa de distância, atualiza o visual e a colisão.
func rebuild() -> void:
	if not is_node_ready() or _path == null or _path.curve == null:
		return
	var poly := _outline()
	if poly.size() < 3:
		return

	var bounds := Rect2(poly[0], Vector2.ZERO)
	for point in poly:
		bounds = bounds.expand(point)
	bounds = bounds.grow(fog_margin)

	var cell := float(resolution)
	var width := ceili(bounds.size.x / cell)
	var height := ceili(bounds.size.y / cell)
	var open := _rasterize(poly, bounds.position, cell, width, height)

	# Distância até a área livre (nas células de névoa) e até a névoa (nas células livres).
	var to_open := _edt(open, width, height, true)
	var to_fog := _edt(open, width, height, false)
	var bytes := PackedByteArray()
	bytes.resize(width * height)
	var range_px := fog_margin
	for i in width * height:
		var signed := (sqrt(to_open[i]) - sqrt(to_fog[i])) * cell
		bytes[i] = int(clampf(signed / (2.0 * range_px) + 0.5, 0.0, 1.0) * 255.0)
	var image := Image.create_from_data(width, height, false, Image.FORMAT_R8, bytes)
	var texture := ImageTexture.create_from_image(image)

	var rect_size := Vector2(width, height) * cell
	_visual.position = bounds.position
	_visual.size = rect_size
	if fog_material != null:
		var fog_mat := fog_material.duplicate() as ShaderMaterial
		fog_mat.set_shader_parameter("dist_tex", texture)
		fog_mat.set_shader_parameter("rect_size", rect_size)
		fog_mat.set_shader_parameter("dist_range", range_px)
		fog_mat.set_shader_parameter("seed", _compute_seed())
		_visual.material = fog_mat

	_build_collision(poly)


## Curva -> polígono (no espaço do FogShape), sem ponto repetido no fim, com cantos arredondados.
func _outline() -> PackedVector2Array:
	var poly := PackedVector2Array()
	for point in _path.curve.tessellate(5, 4.0):
		poly.append(_path.transform * point)
	if poly.size() > 1 and poly[0].distance_to(poly[poly.size() - 1]) < 0.01:
		poly.remove_at(poly.size() - 1)
	for _i in smooth_iterations:
		poly = _chaikin(poly)
	return poly


func _chaikin(poly: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := poly.size()
	for i in count:
		var a := poly[i]
		var b := poly[(i + 1) % count]
		result.append(a.lerp(b, 0.25))
		result.append(a.lerp(b, 0.75))
	return result


## 1 = célula livre (jogável), 0 = névoa. Preenchimento por linhas de varredura.
func _rasterize(poly: PackedVector2Array, origin: Vector2, cell: float, width: int, height: int) -> PackedByteArray:
	var open := PackedByteArray()
	open.resize(width * height)
	var count := poly.size()
	for row in height:
		var y := origin.y + (row + 0.5) * cell
		var xs: Array[float] = []
		for i in count:
			var a := poly[i]
			var b := poly[(i + 1) % count]
			if (a.y <= y) != (b.y <= y):
				xs.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			var first := maxi(ceili((xs[k] - origin.x) / cell - 0.5), 0)
			var last := mini(floori((xs[k + 1] - origin.x) / cell - 0.5), width - 1)
			for col in range(first, last + 1):
				open[row * width + col] = 1
	if invert:
		for i in open.size():
			open[i] = 1 - open[i]
	return open


## Distância euclidiana ao quadrado (em células) até a célula mais próxima de `target_open`.
func _edt(open: PackedByteArray, width: int, height: int, target_open: bool) -> PackedFloat32Array:
	const FAR := 1.0e7
	var grid := PackedFloat32Array()
	grid.resize(width * height)
	for i in grid.size():
		grid[i] = 0.0 if (open[i] == 1) == target_open else FAR

	var longest := maxi(width, height)
	var f := PackedFloat32Array()
	f.resize(longest)
	var d := PackedFloat32Array()
	d.resize(longest)
	var v := PackedInt32Array()
	v.resize(longest)
	var z := PackedFloat32Array()
	z.resize(longest + 1)

	for x in width:
		for y in height:
			f[y] = grid[y * width + x]
		_dt1d(f, height, d, v, z)
		for y in height:
			grid[y * width + x] = d[y]
	for y in height:
		for x in width:
			f[x] = grid[y * width + x]
		_dt1d(f, width, d, v, z)
		for x in width:
			grid[y * width + x] = d[x]
	return grid


## Transformada de distância 1D (Felzenszwalb & Huttenlocher).
func _dt1d(f: PackedFloat32Array, n: int, d: PackedFloat32Array, v: PackedInt32Array, z: PackedFloat32Array) -> void:
	var k := 0
	v[0] = 0
	z[0] = -1.0e20
	z[1] = 1.0e20
	for q in range(1, n):
		var s := ((f[q] + q * q) - (f[v[k]] + v[k] * v[k])) / float(2 * q - 2 * v[k])
		while s <= z[k]:
			k -= 1
			s = ((f[q] + q * q) - (f[v[k]] + v[k] * v[k])) / float(2 * q - 2 * v[k])
		k += 1
		v[k] = q
		z[k] = s
		z[k + 1] = 1.0e20
	k = 0
	for q in n:
		while z[k + 1] < q:
			k += 1
		d[q] = float((q - v[k]) * (q - v[k])) + f[v[k]]


func _build_collision(poly: PackedVector2Array) -> void:
	_shape.disabled = not solid
	# Anel de colisão: a borda deslocada para dentro da névoa.
	var shifted := Geometry2D.offset_polygon(poly, -collision_offset if invert else collision_offset, Geometry2D.JOIN_ROUND)
	var segments := PackedVector2Array()
	for ring: PackedVector2Array in shifted:
		for i in ring.size():
			segments.append(ring[i])
			segments.append(ring[(i + 1) % ring.size()])
	var concave := ConcavePolygonShape2D.new()
	concave.segments = segments
	_shape.shape = concave


func _compute_seed() -> float:
	if not seed_from_position:
		return fog_seed
	return fmod(absf(global_position.x * 0.37 + global_position.y * 0.91) + fog_seed, 100.0)
