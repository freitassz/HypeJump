class_name Prop
extends Plant
## Objetos pequenos de cenário em pixel art feita por código (cada letra da grade é
## 1 pixel do jogo). Caixote e crânio quebram; pedra é só enfeite. Sem colisão.
## Quando a arte de verdade existir, troque o `_draw` por um Sprite2D.

enum Kind { CRATE, ROCK, SKULL }

@export var kind: Kind = Kind.CRATE
## Golpes para quebrar (caixote aguenta 2).
@export var hits: int = 1

## o = contorno, l = claro, m = médio, d = escuro, n = prego.
const CRATE := [
	"oooooooooooo",
	"ollllllllllo",
	"olnmmmmmmnlo",
	"olmdmmmmdmlo",
	"olmmdmmdmmlo",
	"olmmmddmmmlo",
	"olmmmddmmmlo",
	"olmmdmmdmmlo",
	"olmdmmmmdmlo",
	"olnmmmmmmnlo",
	"oddddddddddo",
	"oooooooooooo",
]
## Pixels de rachadura que aparecem depois do primeiro golpe (coluna, linha).
const CRATE_CRACKS := [Vector2i(3, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 5), Vector2i(7, 6), Vector2i(7, 7), Vector2i(8, 8)]
const ROCK := [
	"..oooo..",
	".ollllo.",
	"olllmmmo",
	"olmmmmdo",
	"omdmmddo",
	".oddddo.",
]
const SKULL := [
	"..oooo..",
	".ollllo.",
	"ollllllo",
	"olollolo",
	"ollllllo",
	".ollllo.",
	".oloolo.",
	"..oooo..",
]

var _grid: Array = []
var _palette: Dictionary = {}
var _hits_left: int = 1
var _hit_until_ms: int = 0
var _cracked: bool = false


func _ready() -> void:
	match kind:
		Kind.CRATE:
			_grid = CRATE
			_palette = {"o": Color("1a0c0a"), "l": Color("9a6a3a"), "m": Color("7a4a2a"), "d": Color("4e2e1c"), "n": Color("c8b890")}
			radius = 7.0
			_hits_left = maxi(hits, 1)
		Kind.ROCK:
			_grid = ROCK
			_palette = {"o": Color("1a0c0a"), "l": Color("7a6060"), "m": Color("5a4444"), "d": Color("3a2828")}
			radius = 0.0
		Kind.SKULL:
			_grid = SKULL
			_palette = {"o": Color("1a0c0a"), "l": Color("d8cfb8")}
			radius = 5.0
			_hits_left = 1
	color = _palette["m"] if _palette.has("m") else _palette["l"]
	tip_color = _palette["l"]
	burst_amount = 9 if kind == Kind.CRATE else 6
	if kind != Kind.ROCK:
		add_to_group("breakables")
	queue_redraw()


func smash(direction: Vector2 = Vector2.ZERO) -> void:
	if is_broken():
		return
	# O mesmo golpe passa vários quadros em cima do caixote: só conta uma vez.
	var now := Time.get_ticks_msec()
	if now < _hit_until_ms:
		return
	_hit_until_ms = now + 250
	_hits_left -= 1
	if _hits_left > 0:
		_cracked = true
		_shake(direction)
		Effects.burst(get_parent(), global_position + Vector2(0.0, -5.0), tip_color, 4, 50.0, direction, 80.0, 0.25, 1.5)
		queue_redraw()
		return
	super.smash(direction)


func _shake(direction: Vector2) -> void:
	var push := direction.normalized() * 1.5 if direction != Vector2.ZERO else Vector2(1.5, 0.0)
	var home := position
	var tween := create_tween()
	tween.tween_property(self, "position", home + push, 0.04)
	tween.tween_property(self, "position", home - push * 0.5, 0.05)
	tween.tween_property(self, "position", home, 0.05)


func _draw() -> void:
	if _grid.is_empty():
		return
	var width: int = (_grid[0] as String).length()
	var height: int = _grid.size()
	# Origem no meio da base; a sombra fica 1 pixel abaixo.
	var origin := Vector2(-width / 2.0, -height + 2.0)
	draw_rect(Rect2(origin.x + 1.0, 1.0, width - 2.0, 2.0), Color(0, 0, 0, 0.3))
	for y in height:
		var row: String = _grid[y]
		var x := 0
		while x < width:
			var letter := row[x]
			var start := x
			while x < width and row[x] == letter:
				x += 1
			if _palette.has(letter):
				draw_rect(Rect2(origin + Vector2(start, y), Vector2(x - start, 1)), _palette[letter])
	if _cracked:
		for pixel in CRATE_CRACKS:
			draw_rect(Rect2(origin + Vector2(pixel), Vector2.ONE), _palette["o"])
