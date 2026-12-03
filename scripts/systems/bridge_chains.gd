class_name BridgeChains
extends Node2D
## Correntes que "seguram" as ilhas da ponte (só enfeite). Geradas a partir das ilhas:
## - ligações: ilhas vizinhas, de frente uma para a outra, ganham 1 ou 2 correntes
##   atravessando o vão, com uma barriga caindo;
## - âncoras: quinas livres das ilhas grandes soltam uma corrente que desce
##   para a lava e some no escuro.
## Desenho em pixel de 1px: elos alternam de frente (anel) e de lado (barra).
## Criado pelo `LevelTheme`, embaixo do chão (as pontas entram sob as ilhas).

## Retângulos das ilhas (coordenadas da fase).
var rects: Array[Rect2] = []
var seed_value: int = 5

## Maior vão ligado por corrente (px).
var max_gap: float = 64.0
## Ilhas com os dois lados pelo menos deste tamanho ganham âncoras nas quinas.
var anchor_min_size: float = 110.0
var anchor_length := Vector2(70.0, 110.0)
## Quanto a ponta entra embaixo da ilha (px).
var tuck: float = 5.0
## Distância entre elos (px).
var link_step: float = 5.0

## Cores: bem escuras, com um toque de luz da lava embaixo.
var outline_color: Color = Color("070304")
var body_color: Color = Color("1a0c0d")
var shine_color: Color = Color("33191a")
var glow_color: Color = Color("5a2414")

var _rng := RandomNumberGenerator.new()
# Cada corrente: pontos da curva e onde ela começa a sumir (0 a 1, 1 = não some).
var _chains: Array[Dictionary] = []


func _ready() -> void:
	_rng.seed = seed_value
	_build_links()
	_build_anchors()
	queue_redraw()


# --- Montagem ---

func _build_links() -> void:
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			var a := rects[i]
			var b := rects[j]
			# Vão na vertical, com as ilhas se sobrepondo na horizontal.
			var over_x := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
			var top := a if a.position.y < b.position.y else b
			var bottom := b if top == a else a
			var gap_y := bottom.position.y - top.end.y
			if over_x >= 12.0 and gap_y > 0.0 and gap_y <= max_gap:
				var from_x := maxf(a.position.x, b.position.x)
				for x in _spots(from_x, over_x):
					_add_chain(Vector2(x, top.end.y - tuck), Vector2(x, bottom.position.y + tuck), 1.0)
				continue
			# Vão na horizontal, com as ilhas se sobrepondo na vertical.
			var over_y := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
			var left := a if a.position.x < b.position.x else b
			var right := b if left == a else a
			var gap_x := right.position.x - left.end.x
			if over_y >= 12.0 and gap_x > 0.0 and gap_x <= max_gap:
				var from_y := maxf(a.position.y, b.position.y)
				for y in _spots(from_y, over_y):
					_add_chain(Vector2(left.end.x - tuck, y), Vector2(right.position.x + tuck, y), 1.0)


## Uma corrente no meio da sobreposição, ou duas perto das pontas se couber.
func _spots(start: float, length: float) -> Array[float]:
	if length < 40.0:
		return [roundf(start + length / 2.0)]
	var inset := clampf(length * 0.2, 8.0, 24.0)
	return [roundf(start + inset), roundf(start + length - inset)]


func _build_anchors() -> void:
	for rect in rects:
		if rect.size.x < anchor_min_size or rect.size.y < anchor_min_size:
			continue
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at := rect.get_center() + rect.size * 0.5 * corner
			var direction := Vector2(corner.x, corner.y * 0.8 + 0.3).normalized()
			if _blocked(rect, at, direction):
				continue
			var length := _rng.randf_range(anchor_length.x, anchor_length.y)
			var start := at - corner * Vector2(tuck + 6.0, tuck + 6.0)
			_add_chain(start, at + direction * length, 0.45)


## A quina está virada para outra ilha (a corrente cruzaria a ponte).
func _blocked(own: Rect2, at: Vector2, direction: Vector2) -> bool:
	for rect in rects:
		if rect == own:
			continue
		for step in range(1, 7):
			if rect.grow(10.0).has_point(at + direction * step * 18.0):
				return true
	return false


func _add_chain(from: Vector2, to: Vector2, fade_start: float) -> void:
	var span := to - from
	var length := span.length()
	# Barriga para baixo na tela (o peso); nas verticais, de lado.
	var normal := Vector2(-span.y, span.x).normalized()
	if normal.y < 0.0 or (absf(normal.y) < 0.2 and _rng.randf() < 0.5):
		normal = -normal
	var sag := length * _rng.randf_range(0.12, 0.2)
	var points := PackedVector2Array()
	var count := maxi(int(length / link_step), 2)
	# Amostra fina da curva para espaçar os elos por distância, não por parâmetro.
	var fine := PackedVector2Array()
	for k in count * 4 + 1:
		var t := float(k) / (count * 4)
		fine.append(from + span * t + normal * sag * 4.0 * t * (1.0 - t))
	points.append(fine[0])
	var walked := 0.0
	for k in range(1, fine.size()):
		walked += fine[k].distance_to(fine[k - 1])
		if walked >= link_step:
			walked = 0.0
			points.append(fine[k])
	_chains.append({"points": points, "fade": fade_start})


# --- Desenho ---

func _draw() -> void:
	for chain in _chains:
		var points: PackedVector2Array = chain["points"]
		var fade: float = chain["fade"]
		for k in points.size():
			var t := float(k) / maxf(points.size() - 1, 1)
			# Âncora: some no escuro (vira contorno) e depois desaparece.
			var dark := 0.0 if t < fade else (t - fade) / (1.0 - fade)
			if dark >= 1.0:
				break
			var prev := points[maxi(k - 1, 0)]
			var next := points[mini(k + 1, points.size() - 1)]
			var direction := (next - prev).normalized()
			if direction == Vector2.ZERO:
				direction = Vector2.RIGHT
			_draw_link(points[k].round(), direction, k % 2 == 0, dark)


## Um elo. De frente: anel oval (7x5 por fora, furo no meio). De lado: barra fina.
func _draw_link(center: Vector2, direction: Vector2, open: bool, dark: float) -> void:
	var side := Vector2(-direction.y, direction.x)
	var half_long := 4.0
	var half_wide := 2.8 if open else 1.2
	for y in range(-5, 6):
		for x in range(-5, 6):
			var offset := Vector2(x, y)
			var u := offset.dot(direction) / half_long
			var v := offset.dot(side) / half_wide
			var r := u * u + v * v
			if r > 1.0:
				continue
			var color := body_color
			if r > 0.66:
				color = outline_color
			elif open and r < 0.22:
				# Furo do anel: deixa ver o que está atrás.
				continue
			elif offset.dot(Vector2(-1, -1)) > 0.8:
				color = shine_color
			elif offset.y > 0.8:
				# Lava iluminando o lado de baixo do elo.
				color = glow_color
			if dark > 0.0:
				color = color.lerp(outline_color, clampf(dark * 1.6, 0.0, 1.0))
				color.a = 1.0 - dark
			draw_rect(Rect2(center + offset, Vector2.ONE), color)
